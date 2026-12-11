// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'costs_tips.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CostsSummary _$CostsSummaryFromJson(Map<String, dynamic> json) =>
    _CostsSummary(
      totalCents: (json['totalCents'] as num).toInt(),
      currency: json['currency'] as String? ?? defaultCurrency,
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => FeedbackItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <FeedbackItem>[],
      manual:
          (json['manual'] as List<dynamic>?)
              ?.map((e) => ManualCost.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <ManualCost>[],
    );

Map<String, dynamic> _$CostsSummaryToJson(_CostsSummary instance) =>
    <String, dynamic>{
      'totalCents': instance.totalCents,
      'currency': instance.currency,
      'items': instance.items.map((e) => e.toJson()).toList(),
      'manual': instance.manual.map((e) => e.toJson()).toList(),
    };

_CostCategory _$CostCategoryFromJson(Map<String, dynamic> json) =>
    _CostCategory(
      id: (json['id'] as num).toInt(),
      emoji: json['emoji'] as String?,
      name: json['name'] as String,
    );

Map<String, dynamic> _$CostCategoryToJson(_CostCategory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'emoji': instance.emoji,
      'name': instance.name,
    };

_ManualCost _$ManualCostFromJson(Map<String, dynamic> json) => _ManualCost(
  id: (json['id'] as num).toInt(),
  date: json['date'] as String,
  description: json['description'] as String,
  amountCents: (json['amountCents'] as num).toInt(),
  category: CostCategory.fromJson(json['category'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ManualCostToJson(_ManualCost instance) =>
    <String, dynamic>{
      'id': instance.id,
      'date': instance.date,
      'description': instance.description,
      'amountCents': instance.amountCents,
      'category': instance.category.toJson(),
    };

_Tip _$TipFromJson(Map<String, dynamic> json) => _Tip(
  name: json['name'] as String,
  amountCents: (json['amountCents'] as num).toInt(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  id: (json['id'] as num?)?.toInt(),
  manual: json['manual'] as bool? ?? false,
  date: json['date'] as String?,
  emoji: json['emoji'] as String?,
  title: json['title'] as String?,
);

Map<String, dynamic> _$TipToJson(_Tip instance) => <String, dynamic>{
  'name': instance.name,
  'amountCents': instance.amountCents,
  'createdAt': instance.createdAt.toIso8601String(),
  'id': instance.id,
  'manual': instance.manual,
  'date': instance.date,
  'emoji': instance.emoji,
  'title': instance.title,
};

_TipsSummary _$TipsSummaryFromJson(Map<String, dynamic> json) => _TipsSummary(
  totalCents: (json['totalCents'] as num).toInt(),
  currency: json['currency'] as String? ?? defaultCurrency,
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => Tip.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Tip>[],
  checkedAt:
      json['checkedAt'] == null
          ? null
          : DateTime.parse(json['checkedAt'] as String),
  refresh: $enumDecodeNullable(
    _$TipsRefreshEnumMap,
    json['refresh'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
);

Map<String, dynamic> _$TipsSummaryToJson(_TipsSummary instance) =>
    <String, dynamic>{
      'totalCents': instance.totalCents,
      'currency': instance.currency,
      'items': instance.items.map((e) => e.toJson()).toList(),
      'checkedAt': instance.checkedAt?.toIso8601String(),
    };

const _$TipsRefreshEnumMap = {
  TipsRefresh.done: 'done',
  TipsRefresh.tooSoon: 'too_soon',
  TipsRefresh.failed: 'failed',
};
