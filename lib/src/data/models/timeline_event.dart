import 'package:freezed_annotation/freezed_annotation.dart';

part 'timeline_event.freezed.dart';
part 'timeline_event.g.dart';

/// What happened to a feedback, as listed in the Timeline sheet.
enum TimelineKind {
  created,
  edited,
  planned,
  @JsonValue('in_progress')
  inProgress,
  done,
}

/// One line of a feedback's Timeline sheet.
@freezed
abstract class TimelineEvent with _$TimelineEvent {
  const factory TimelineEvent({
    /// Null for a kind this version of the package doesn't know yet; such
    /// events are left out.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) TimelineKind? kind,
    required DateTime at,
  }) = _TimelineEvent;

  factory TimelineEvent.fromJson(Map<String, dynamic> json) => _$TimelineEventFromJson(json);
}
