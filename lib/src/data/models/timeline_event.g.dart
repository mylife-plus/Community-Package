// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timeline_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TimelineEvent _$TimelineEventFromJson(Map<String, dynamic> json) =>
    _TimelineEvent(
      kind: $enumDecodeNullable(
        _$TimelineKindEnumMap,
        json['kind'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      at: DateTime.parse(json['at'] as String),
    );

Map<String, dynamic> _$TimelineEventToJson(_TimelineEvent instance) =>
    <String, dynamic>{
      'kind': _$TimelineKindEnumMap[instance.kind],
      'at': instance.at.toIso8601String(),
    };

const _$TimelineKindEnumMap = {
  TimelineKind.created: 'created',
  TimelineKind.edited: 'edited',
  TimelineKind.planned: 'planned',
  TimelineKind.inProgress: 'in_progress',
  TimelineKind.done: 'done',
};
