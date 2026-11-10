// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'block_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BlockInfo _$BlockInfoFromJson(Map<String, dynamic> json) => _BlockInfo(
  reason: $enumDecodeNullable(
    _$BlockReasonEnumMap,
    json['reason'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  until: DateTime.parse(json['until'] as String),
  targetType: $enumDecode(_$BlockTargetEnumMap, json['targetType']),
  targetText: json['targetText'] as String,
  feedbackNumber: (json['feedbackNumber'] as num).toInt(),
);

Map<String, dynamic> _$BlockInfoToJson(_BlockInfo instance) =>
    <String, dynamic>{
      'reason': _$BlockReasonEnumMap[instance.reason],
      'until': instance.until.toIso8601String(),
      'targetType': _$BlockTargetEnumMap[instance.targetType]!,
      'targetText': instance.targetText,
      'feedbackNumber': instance.feedbackNumber,
    };

const _$BlockReasonEnumMap = {
  BlockReason.privateInfo: 'private_info',
  BlockReason.unrelated: 'unrelated',
  BlockReason.hate: 'hate',
};

const _$BlockTargetEnumMap = {
  BlockTarget.feedback: 'feedback',
  BlockTarget.comment: 'comment',
};
