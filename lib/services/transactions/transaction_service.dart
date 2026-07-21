import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wangku/models/transaction/transaction_model.dart';
import 'package:wangku/models/category/category_model.dart';


// Service yang menangani seluruh proses pengelolaan transaksi dan kategori,
// termasuk komunikasi dengan database Supabase serta fitur realtime.
class TransactionService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const String _transactionsTable = 'transactions';
  static const String _categoriesTable = 'categories';


// Mengaktifkan realtime listener transaksi agar perubahan data langsung diperbarui pada aplikasi.
  RealtimeChannel? _transactionChannel;
  RealtimeChannel? _categoryChannel;

  void subscribeToTransactions(String userId, void Function() onChanged) {
    _transactionChannel?.unsubscribe();
    _transactionChannel = _supabase
        .channel('transactions_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: _transactionsTable,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onChanged(),
        )
        .subscribe();
  }

// Menghentikan realtime listener transaksi.
  void unsubscribeTransactions() {
    _transactionChannel?.unsubscribe();
    _transactionChannel = null;
  }


// Mengaktifkan realtime listener kategori agar data kategori selalu sinkron dengan database.
  void subscribeToCategories(String userId, void Function() onChanged) {
    _categoryChannel?.unsubscribe();
    _categoryChannel = _supabase
        .channel('categories_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: _categoriesTable,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onChanged(),
        )
        .subscribe();
  }

// Menghentikan realtime listener kategori.
  void unsubscribeCategories() {
    _categoryChannel?.unsubscribe();
    _categoryChannel = null;
  }

// Mengubah objek DateTime menjadi format tanggal yang sesuai untuk proses query ke database.
  static String _dateStr(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // Mengambil daftar transaksi pengguna dari database berdasarkan user dan rentang tanggal yang dipilih.
  Future<List<TransactionModel>> fetchTransactions({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = _supabase
          .from(_transactionsTable)
          .select('''
            id, user_id, category_id, amount, note, date, type,
            categories:category_id(id, name, icon, color, type)
          ''')
          .eq('user_id', userId);

      if (startDate != null) {
        query = query.gte('date', _dateStr(startDate));
      }
      if (endDate != null) {
        query = query.lt('date', _dateStr(endDate));
      }

      final response = await query
          .order('date', ascending: false)
          .order('created_at', ascending: false);

      // Parse response dengan relation category
      return (response as List<dynamic>).map((data) {
        final txn = TransactionModel.fromJson(data);
        final categoryData = data['categories'];
        final category = categoryData != null
            ? CategoryModel.fromJson(categoryData)
            : null;
        return txn.copyWith(category: category);
      }).toList();
    } catch (e) {
      throw Exception('Gagal fetch transaksi: ${e.toString()}');
    }
  }

  // Mengambil satu data transaksi berdasarkan id beserta informasi kategori yang terkait.
  Future<TransactionModel?> getTransaction(String transactionId) async {
    try {
      final response = await _supabase
          .from(_transactionsTable)
          .select('''
            id, user_id, category_id, amount, note, date, type,
            categories:category_id(id, name, icon, color, type)
          ''')
          .eq('id', transactionId)
          .maybeSingle();

      if (response == null) return null;

      final txn = TransactionModel.fromJson(response);
      final categoryData = response['categories'];
      final category = categoryData != null
          ? CategoryModel.fromJson(categoryData)
          : null;
      return txn.copyWith(category: category);
    } catch (e) {
      throw Exception('Gagal fetch transaksi: ${e.toString()}');
    }
  }

  // Menyimpan transaksi baru ke database Supabase kemudian mengembalikan data transaksi yang berhasil disimpan.
  Future<TransactionModel> createTransaction(
    TransactionModel transaction,
  ) async {
    try {
      final data = transaction.toJson();
      final response = await _supabase
          .from(_transactionsTable)
          .insert(data)
          .select('''
            id, user_id, category_id, amount, note, date, type,
            categories:category_id(id, name, icon, color, type)
          ''')
          .single();

      final txn = TransactionModel.fromJson(response);
      final categoryData = response['categories'];
      final category = categoryData != null
          ? CategoryModel.fromJson(categoryData)
          : null;
      return txn.copyWith(category: category);
    } catch (e) {
      throw Exception('Gagal membuat transaksi: ${e.toString()}');
    }
  }

  // Memperbarui data transaksi berdasarkan id transaksi dengan data terbaru yang dimasukkan pengguna.
  Future<TransactionModel> updateTransaction(
    String transactionId,
    TransactionModel transaction,
  ) async {
    try {
      final data = transaction.toJson();
      // Hapus field yang read-only
      data.remove('id');
      data.remove('user_id');

      final response = await _supabase
          .from(_transactionsTable)
          .update(data)
          .eq('id', transactionId)
          .select('''
            id, user_id, category_id, amount, note, date, type,
            categories:category_id(id, name, icon, color, type)
          ''')
          .single();

      final txn = TransactionModel.fromJson(response);
      final categoryData = response['categories'];
      final category = categoryData != null
          ? CategoryModel.fromJson(categoryData)
          : null;
      return txn.copyWith(category: category);
    } catch (e) {
      throw Exception('Gagal update transaksi: ${e.toString()}');
    }
  }

  // Menghapus transaksi yang dipilih pengguna dari database.
  Future<void> deleteTransaction(String transactionId) async {
    try {
      await _supabase.from(_transactionsTable).delete().eq('id', transactionId);
    } catch (e) {
      throw Exception('Gagal hapus transaksi: ${e.toString()}');
    }
  }

  // Mengambil seluruh kategori bawaan dan kategori yang dibuat oleh pengguna.
  Future<List<CategoryModel>> getCategories(String userId) async {
    try {
      final response = await _supabase
          .from(_categoriesTable)
          .select()
          .or('user_id.is.null,user_id.eq.$userId')
          .order('name', ascending: true);

      return (response as List<dynamic>)
          .map((data) => CategoryModel.fromJson(data))
          .toList();
    } catch (e) {
      throw Exception('Gagal fetch kategori: ${e.toString()}');
    }
  }

  // Create kategori baru yang dibuat pengguna ke database.
  Future<CategoryModel> createCategory(CategoryModel category) async {
    try {
      final data = category.toJson();
      data.remove('id'); // let db generate UUID

      final response = await _supabase
          .from(_categoriesTable)
          .insert(data)
          .select()
          .single();

      return CategoryModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal membuat kategori custom: ${e.toString()}');
    }
  }

  // Memperbarui informasi kategori yang telah dipilih pengguna.
  Future<CategoryModel> updateCategory(CategoryModel category) async {
    try {
      final data = category.toJson();
      data.remove('id');
      data.remove('user_id');

      final response = await _supabase
          .from(_categoriesTable)
          .update(data)
          .eq('id', category.id)
          .select()
          .single();

      return CategoryModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal update kategori: ${e.toString()}');
    }
  }

  // Menghapus kategori milik pengguna dari database.
  Future<void> deleteCategory(CategoryModel category) async {
    try {
      await _supabase
          .from(_categoriesTable)
          .delete()
          .eq('id', category.id)
          .eq('user_id', category.userId!);
    } catch (e) {
      throw Exception('Gagal hapus kategori: ${e.toString()}');
    }
  }

  // Mengambil data kategori berdasarkan tipe (income/expense) yang dipilih pengguna
  Future<List<CategoryModel>> getCategoriesByType(String type) async {
    try {
      final response = await _supabase
          .from(_categoriesTable)
          .select()
          .eq('type', type)
          .order('name', ascending: true);

      return (response as List<dynamic>)
          .map((data) => CategoryModel.fromJson(data))
          .toList();
    } catch (e) {
      throw Exception('Gagal fetch kategori: ${e.toString()}');
    }
  }

  // Aggregate transaksi via RPC — DB melakukan SUM()
  // Menghitung total pemasukan dan pengeluaran bulanan menggunakan fungsi RPC pada database Supabase.
  Future<Map<String, double>> getMonthlyAggregates({
    required String userId,
    required DateTime month,
  }) async {
    try {
      final startDate = DateTime(month.year, month.month, 1);
      final endDate = DateTime(month.year, month.month + 1, 1);

      final response = await _supabase.rpc(
        'get_monthly_aggregates',
        params: {
          'p_user_id': userId,
          'p_start_date': _dateStr(startDate),
          'p_end_date': _dateStr(endDate),
        },
      );

      final data = response as Map<String, dynamic>;
      return {
        'total_income': (data['total_income'] as num).toDouble(),
        'total_expense': (data['total_expense'] as num).toDouble(),
      };
    } catch (e) {
      throw Exception('Gagal fetch aggregate: ${e.toString()}');
    }
  }

  // Aggregate seluruh transaksi user (all-time), bukan cuma satu bulan.
  // Reuse RPC get_monthly_aggregates dengan rentang tanggal yang sangat lebar.
  // Menghitung total seluruh transaksi pengguna dari seluruh riwayat transaksi.
  Future<Map<String, double>> getAllTimeAggregates({
    required String userId,
  }) async {
    try {
      final response = await _supabase.rpc(
        'get_monthly_aggregates',
        params: {
          'p_user_id': userId,
          'p_start_date': _dateStr(DateTime(2000, 1, 1)),
          'p_end_date': _dateStr(DateTime(2100, 1, 1)),
        },
      );

      final data = response as Map<String, dynamic>;
      return {
        'total_income': (data['total_income'] as num).toDouble(),
        'total_expense': (data['total_expense'] as num).toDouble(),
      };
    } catch (e) {
      throw Exception('Gagal fetch all-time aggregate: ${e.toString()}');
    }
  }

  // Get kategori distribution untuk pie chart
  // Return: List<{"category": "...", "total": 0, "color": "..."}> untuk bulan tertentu
  // Mengelompokkan total transaksi berdasarkan kategori sebagai sumber data grafik pie chart.
  Future<List<Map<String, dynamic>>> getCategoryDistribution({
    required String userId,
    required DateTime month,
    required String type, // 'expense' atau 'income'
  }) async {
    try {
      final startDate = DateTime(month.year, month.month, 1);
      final endDate = DateTime(month.year, month.month + 1, 1);

      final response = await _supabase
          .from(_transactionsTable)
          .select('''
            amount, category_id,
            categories:category_id(id, name, color)
          ''')
          .eq('user_id', userId)
          .eq('type', type)
          .gte('date', _dateStr(startDate))
          .lt('date', _dateStr(endDate));

      // Group by category
      final Map<String, Map<String, dynamic>> grouped = {};

      for (final row in response as List<dynamic>) {
        final amount = (row['amount'] as num).toDouble();
        final categoryData = row['categories'];
        final categoryName = categoryData != null
            ? categoryData['name'] as String
            : 'Uncategorized';
        final categoryColor = categoryData != null
            ? categoryData['color'] as String
            : '#CCCCCC';

        if (!grouped.containsKey(categoryName)) {
          grouped[categoryName] = {
            'category': categoryName,
            'total': 0.0,
            'color': categoryColor,
          };
        }
        grouped[categoryName]!['total'] += amount;
      }

      return grouped.values.toList();
    } catch (e) {
      throw Exception('Gagal fetch category distribution: ${e.toString()}');
    }
  }
}
