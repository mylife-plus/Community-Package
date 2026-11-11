// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'costs_tips.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CostsSummary _$CostsSummaryFromJson(Map<String, dynamic> json) =>
    _CostsSummary(
      totalCents: (json['totalCents'] as num).toInt(),
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => FeedbackItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <FeedbackItem>[],
    );

Map<String, dynamic> _$CostsSummaryToJson(_CostsSummary instance) =>
    <String, dynamic>{
      'totalCents': instance.totalCents,
      'items': instance.items.map((e) => e.toJson()).toList(),
    };

_Tip _$TipFromJson(Map<String, dynamic> json) => _Tip(
  name: json['name'] as String,
  amountCents: (json['amountCents'] as num).toInt(),
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$TipToJson(_Tip instance) => <String, dynamic>{
  'name': instance.name,
  'amountCents': instance.amountCents,
  'createdAt': instance.createdAt.toIso8601String(),
};

_TipsSummary _$TipsSummaryFromJson(Map<String, dynamic> json) => _TipsSummary(
  totalCents: (json['totalCents'] as num).toInt(),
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
      'items': instance.items.map((e) => e.toJson()).toList(),
      'checkedAt': instance.checkedAt?.toIso8601String(),
    };

const _$TipsRefreshEnumMap = {
  TipsRefresh.done: 'done',
  TipsRefresh.tooSoon: 'too_soon',
  TipsRefresh.failed: 'failed',
};
