import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wangku/models/category/category_model.dart';

part 'transaction_model.freezed.dart';
part 'transaction_model.g.dart';

// Mendefinisikan model data transaksi beserta atribut yang digunakan pada aplikasi.
@freezed
abstract class TransactionModel with _$TransactionModel {
  const factory TransactionModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'category_id') required String categoryId,
    required double amount,
    required String note,
    @JsonKey(fromJson: _dateFromJson, toJson: _dateToJson)
    required DateTime date,
    @Default('expense') String type, // 'income' or 'expense'
    @JsonKey(includeFromJson: false, includeToJson: false)
    CategoryModel? category, // Untuk join relation lokal
  }) = _TransactionModel;

  // Mengubah data JSON dari database menjadi objek TransactionModel.
  factory TransactionModel.fromJson(Map<String, dynamic> json) =>
      _$TransactionModelFromJson(json);
}

// Mengubah data tanggal dari format String menjadi objek DateTime.
DateTime _dateFromJson(String value) {
  final parsed = DateTime.parse(value);
  return DateTime(parsed.year, parsed.month, parsed.day);
}

// Mengubah objek DateTime menjadi format String sebelum disimpan ke database.
String _dateToJson(DateTime value) {
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
