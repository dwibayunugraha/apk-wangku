import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:wangku/providers/auth/auth_provider.dart';
import 'package:wangku/providers/transactions/transaction_provider.dart';
import 'package:wangku/providers/dashboard/dashboard_provider.dart';
import 'package:wangku/providers/notifications/notification_center_provider.dart';
import 'package:wangku/providers/budget/budget_provider.dart';
import 'package:wangku/providers/budget/reminder_provider.dart';
import 'package:wangku/providers/reports/report_provider.dart';
import 'package:wangku/config/router.dart';
import 'package:wangku/constants/app_assets.dart';
import 'package:wangku/theme/app_colors.dart';
import 'package:wangku/theme/app_theme.dart';
import 'package:wangku/services/notifications/notification_service.dart';
import 'package:wangku/services/budget/budget_background_worker.dart';
import 'package:wangku/providers/connectivity/connectivity_provider.dart';
import 'package:wangku/widgets/no_internet_overlay.dart';
import 'package:workmanager/workmanager.dart';

import 'package:wangku/config/supabase_config.dart';

const String _supabaseUrl = SupabaseConfig.url;
const String _supabaseAnonKey = SupabaseConfig.anonKey;
const Duration _minimumSplashDuration = Duration(milliseconds: 1400);
const double _splashLogoWidth = 220;
const AssetImage _splashLogoImage = AssetImage(AppAssets.logo);

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  binding.deferFirstFrame();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));

  runApp(const WangkuBootstrapApp());
}

Future<void> _initializeCoreServices() async {
  if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
    throw Exception(
      'SUPABASE_URL atau SUPABASE_ANON_KEY belum di-set. '
      'Jalankan app dengan --dart-define.',
    );
  }

  // Inisialisasi Supabase
  await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);

  // Inisialisasi locale data untuk DateFormat (mis. id_ID)
  await initializeDateFormatting('id_ID');
}

Future<void> _initializeDeferredServices() async {
  try {
    // Inisialisasi notifikasi lokal
    await NotificationService.instance.initialize();

    // Inisialisasi WorkManager untuk background budget checks
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      'budget_check',
      budgetCheckTask,
      frequency: const Duration(hours: 6),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(networkType: NetworkType.notRequired),
    );
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'startup',
        context: ErrorDescription('while initializing deferred services'),
      ),
    );
  }
}

class WangkuBootstrapApp extends StatefulWidget {
  const WangkuBootstrapApp({super.key});

  @override
  State<WangkuBootstrapApp> createState() => _WangkuBootstrapAppState();
}

class _WangkuBootstrapAppState extends State<WangkuBootstrapApp> {
  Object? _startupError;
  bool _isReady = false;
  bool _isPreparingFirstFrame = false;

  @override
  void initState() {
    super.initState();
    unawaited(_startApp());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isPreparingFirstFrame) return;

    _isPreparingFirstFrame = true;
    unawaited(_prepareFirstFlutterFrame());
  }

  Future<void> _prepareFirstFlutterFrame() async {
    try {
      await precacheImage(_splashLogoImage, context);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'startup',
          context: ErrorDescription('while preparing the first Flutter frame'),
        ),
      );
    } finally {
      WidgetsBinding.instance.allowFirstFrame();
    }
  }

  Future<void> _startApp() async {
    try {
      await Future.wait([
        _initializeCoreServices(),
        Future<void>.delayed(_minimumSplashDuration),
      ]);
      if (!mounted) return;

      setState(() => _isReady = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_initializeDeferredServices());
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _startupError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_startupError != null) {
      return StartupErrorApp(error: _startupError!);
    }

    if (!_isReady) {
      return const StartupSplashApp();
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProxyProvider<TransactionProvider, DashboardProvider>(
          create: (_) => DashboardProvider(),
          update: (_, txnProvider, dashboardProvider) {
            final provider = dashboardProvider ?? DashboardProvider();
            provider.initialize(txnProvider);
            return provider;
          },
        ),
        // BudgetProvider depends on TransactionProvider — kept at global level
        // to prevent InheritedNotifierElement reconciliation on every tab switch
        ChangeNotifierProxyProvider<TransactionProvider, BudgetProvider>(
          create: (ctx) =>
              BudgetProvider(txnProvider: ctx.read<TransactionProvider>()),
          update: (_, txnProvider, budgetProvider) =>
              budgetProvider ?? BudgetProvider(txnProvider: txnProvider),
        ),
        ChangeNotifierProvider(create: (_) => ReminderProvider()),
        ChangeNotifierProvider(create: (_) => NotificationCenterProvider()),
        ChangeNotifierProxyProvider<TransactionProvider, ReportProvider>(
          create: (_) => ReportProvider(),
          update: (_, txnProvider, reportProvider) {
            final provider = reportProvider ?? ReportProvider();
            provider.attachTransactionProvider(txnProvider);
            return provider;
          },
        ),
      ],
      child: const WangkuApp(),
    );
  }
}

class StartupSplashApp extends StatelessWidget {
  const StartupSplashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wangku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const StartupSplashPage(),
    );
  }
}

class StartupSplashPage extends StatelessWidget {
  const StartupSplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, _) {
            return Stack(
              children: [
                Align(
                  alignment: const Alignment(0, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image(
                        image: _splashLogoImage,
                        width: _splashLogoWidth,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                          children: const [
                            TextSpan(
                              text: 'Wang',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                            TextSpan(
                              text: 'ku',
                              style: TextStyle(color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: const Alignment(0, 0.9),
                  child: Text(
                    'Kelola uangmu dengan mudah',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.hint,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wangku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: StartupErrorPage(error: error),
    );
  }
}

class StartupErrorPage extends StatelessWidget {
  const StartupErrorPage({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.error,
                  size: 42,
                ),
                const SizedBox(height: 16),
                Text(
                  'Aplikasi belum bisa dibuka',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WangkuApp extends StatelessWidget {
  const WangkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Inisialisasi ScreenUtil untuk ukuran yang responsif
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'Wangku',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: appRouter,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          builder: (context, routerChild) =>
              NoInternetOverlay(child: routerChild ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
