// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budget_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BudgetModel _$BudgetModelFromJson(Map<String, dynamic> json) => _BudgetModel(
  userId: json['user_id'] as String,
  categoryId: json['category_id'] as String,
  amount: (json['amount'] as num).toDouble(),
  updatedAt: _dateTimeFromJson(json['updated_at'] as String?),
);

Map<String, dynamic> _$BudgetModelToJson(_BudgetModel instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'category_id': instance.categoryId,
      'amount': instance.amount,
      'updated_at': _dateTimeToJson(instance.updatedAt),
    };
