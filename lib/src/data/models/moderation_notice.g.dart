// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'moderation_notice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ModerationNotice _$ModerationNoticeFromJson(
  Map<String, dynamic> json,
) => _ModerationNotice(
  id: (json['id'] as num?)?.toInt(),
  reason: $enumDecodeNullable(
    _$BlockReasonEnumMap,
    json['reason'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  note: json['note'] as String?,
  until: json['until'] == null ? null : DateTime.parse(json['until'] as String),
  targetType: $enumDecode(_$BlockTargetEnumMap, json['targetType']),
  targetText: json['targetText'] as String,
  feedbackNumber: (json['feedbackNumber'] as num).toInt(),
);

Map<String, dynamic> _$ModerationNoticeToJson(_ModerationNotice instance) =>
    <String, dynamic>{
      'id': instance.id,
      'reason': _$BlockReasonEnumMap[instance.reason],
      'note': instance.note,
      'until': instance.until?.toIso8601String(),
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
