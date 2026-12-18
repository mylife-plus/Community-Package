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
  postedAt:
      json['postedAt'] == null
          ? null
          : DateTime.parse(json['postedAt'] as String),
  feedbackType: $enumDecodeNullable(
    _$FeedbackTypeEnumMap,
    json['feedbackType'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  description: json['description'] as String?,
  steps: (json['steps'] as List<dynamic>?)?.map((e) => e as String).toList(),
  screenPath: json['screenPath'] as String?,
  osVersion: json['osVersion'] as String?,
  appVersion: json['appVersion'] as String?,
  deviceModel: json['deviceModel'] as String?,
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
      'postedAt': instance.postedAt?.toIso8601String(),
      'feedbackType': _$FeedbackTypeEnumMap[instance.feedbackType],
      'description': instance.description,
      'steps': instance.steps,
      'screenPath': instance.screenPath,
      'osVersion': instance.osVersion,
      'appVersion': instance.appVersion,
      'deviceModel': instance.deviceModel,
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

const _$FeedbackTypeEnumMap = {
  FeedbackType.improvement: 'improvement',
  FeedbackType.problem: 'problem',
  FeedbackType.idea: 'idea',
};
