import 'package:uuid/uuid.dart';
import 'package:wangku/models/transaction/transaction_model.dart';
import 'package:wangku/models/category/category_model.dart';
import 'package:wangku/services/transactions/transaction_service.dart';


// Mendefinisikan kontrak fungsi yang harus diimplementasikan untuk mengelola transaksi, kategori, dan data laporan.
abstract class ITransactionRepository {
  Future<List<TransactionModel>> getTransactions({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<TransactionModel> addTransaction(TransactionModel transaction);
  Future<TransactionModel> updateTransaction(
    String id,
    TransactionModel transaction,
  );
  Future<void> deleteTransaction(String id);
  Future<List<CategoryModel>> getCategories({
    required String userId,
    String? type,
  });
  Future<CategoryModel> createCategory(CategoryModel category);
  Future<CategoryModel> updateCategory(CategoryModel category);
  Future<void> deleteCategory(CategoryModel category);
  Future<Map<String, double>> getMonthlyAggregates({
    required String userId,
    required DateTime month,
  });
  Future<Map<String, double>> getAllTimeAggregates({required String userId});
  Future<List<Map<String, dynamic>>> getCategoryDistribution({
    required String userId,
    required DateTime month,
    required String type,
  });
}

// Menghubungkan provider dengan TransactionService untuk menjalankan seluruh proses pengelolaan transaksi dan kategori.
class TransactionRepository implements ITransactionRepository {
  final TransactionService _service = TransactionService();

  @override
  // Meminta daftar transaksi dari TransactionService berdasarkan pengguna dan rentang tanggal.
  Future<List<TransactionModel>> getTransactions({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return _service.fetchTransactions(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  // Menyiapkan data transaksi dengan membuat UUID apabila belum tersedia, kemudian meneruskannya ke TransactionService.
  @override
  Future<TransactionModel> addTransaction(TransactionModel transaction) async {
    final newTx = transaction.id.isEmpty
        ? transaction.copyWith(id: const Uuid().v4())
        : transaction;
    return _service.createTransaction(newTx);
  }

  // Meneruskan permintaan pembaruan transaksi ke TransactionService.
  @override
  Future<TransactionModel> updateTransaction(
    String id,
    TransactionModel transaction,
  ) async {
    return _service.updateTransaction(id, transaction);
  }

  // Meneruskan permintaan penghapusan transaksi ke TransactionService.
  @override
  Future<void> deleteTransaction(String id) async {
    await _service.deleteTransaction(id);
  }

  // Meminta daftar kategori dari TransactionService kemudian memfilter berdasarkan jenis transaksi apabila diperlukan.
  @override
  Future<List<CategoryModel>> getCategories({
    required String userId,
    String? type,
  }) async {
    final categories = await _service.getCategories(userId);
    if (type != null) {
      return categories.where((c) => c.type == type).toList();
    }
    return categories;
  }

  // Meneruskan permintaan penambahan kategori ke TransactionService.
  @override
  Future<CategoryModel> createCategory(CategoryModel category) async {
    return _service.createCategory(category);
  }

  // Meneruskan permintaan pembaruan kategori ke TransactionService.
  @override
  Future<CategoryModel> updateCategory(CategoryModel category) async {
    return _service.updateCategory(category);
  }

  // Meneruskan permintaan penghapusan kategori ke TransactionService.
  @override
  Future<void> deleteCategory(CategoryModel category) async {
    await _service.deleteCategory(category);
  }

  // Meminta data ringkasan pemasukan dan pengeluaran bulanan dari TransactionService.
  @override
  Future<Map<String, double>> getMonthlyAggregates({
    required String userId,
    required DateTime month,
  }) async {
    return _service.getMonthlyAggregates(userId: userId, month: month);
  }

  // Meminta data ringkasan seluruh transaksi pengguna dari TransactionService.
  @override
  Future<Map<String, double>> getAllTimeAggregates({
    required String userId,
  }) async {
    return _service.getAllTimeAggregates(userId: userId);
  }

  // Meminta data distribusi transaksi berdasarkan kategori untuk kebutuhan grafik pie chart.
  @override
  Future<List<Map<String, dynamic>>> getCategoryDistribution({
    required String userId,
    required DateTime month,
    required String type,
  }) async {
    return _service.getCategoryDistribution(
      userId: userId,
      month: month,
      type: type,
    );
  }

  // Meneruskan permintaan untuk mengaktifkan listener realtime transaksi ke TransactionService.
  void subscribeToTransactions(String userId, void Function() onChanged) {
    _service.subscribeToTransactions(userId, onChanged);
  }

  // Meneruskan permintaan untuk menghentikan listener realtime transaksi.
  void unsubscribeTransactions() {
    _service.unsubscribeTransactions();
  }

  // Meneruskan permintaan untuk mengaktifkan listener realtime kategori ke TransactionService.
  void subscribeToCategories(String userId, void Function() onChanged) {
    _service.subscribeToCategories(userId, onChanged);
  }

  // Meneruskan permintaan untuk menghentikan listener realtime kategori.
  void unsubscribeCategories() {
    _service.unsubscribeCategories();
  }
}
