import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../core/errors/app_error.dart';
import 'block_info.dart';
import 'feedback_item.dart';

part 'moderation_notice.freezed.dart';
part 'moderation_notice.g.dart';

/// What the admin tells an author whose feedback or comment they deleted
/// for breaking a rule: the deleted text, the rule, an optional note and,
/// while it lasts, the end of the block that came with it. From
/// `GET /me/notices`, or from a `blocked` error. Never carries an ID of the
/// user.
@freezed
abstract class ModerationNotice with _$ModerationNotice {
  const factory ModerationNotice({
    /// The notice to mark as seen; null in a `blocked` error, where the
    /// server marks it itself.
    int? id,

    /// Null for a rule this version of the package doesn't know yet.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? reason,

    /// The admin's note, or null.
    String? note,

    /// When the block ends; null without a block or once it has ended.
    DateTime? until,
    required BlockTarget targetType,
    required String targetText,

    /// The deleted feedback's number, or the number of the feedback the
    /// deleted comment was on.
    required int feedbackNumber,

    /// When the deleted feedback or comment was posted. Null on notices
    /// from before the backend kept it; the popup then shows only the text.
    DateTime? postedAt,

    /// The deleted feedback's type; null for a comment, or a type this
    /// version of the package doesn't know.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackType? feedbackType,

    /// A deleted Problem's fields, as on its card.
    String? description,
    List<String>? steps,
    String? screenPath,
    String? osVersion,
    String? appVersion,
    String? deviceModel,
  }) = _ModerationNotice;

  factory ModerationNotice.fromJson(Map<String, dynamic> json) => _$ModerationNoticeFromJson(json);
}

/// The notice behind [error] when it says the user is blocked, or null when
/// [error] is something else or its details can't be read (the caller then
/// shows its usual message).
ModerationNotice? blockedNoticeOf(AppError error) {
  final details = error.details;
  if (error.type != AppErrorType.blocked || details == null) return null;
  try {
    return ModerationNotice.fromJson(details);
  } on Object catch (e) {
    // fromJson throws TypeError or FormatException for unexpected shapes.
    debugPrint('community: unreadable block details: $e');
    return null;
  }
}

/// What the admin chose when deleting someone else's feedback or comment:
/// the broken rule, an optional note to the author, and how many days the
/// author is blocked for, if at all.
@immutable
class ModerationChoice {
  const ModerationChoice({required this.reason, this.note, this.days});

  /// Longest note, in characters, as the backend checks it.
  static const maxNoteLength = 200;

  /// Longest block, in days. There is no permanent block.
  static const maxBlockDays = 365;

  final BlockReason reason;
  final String? note;
  final int? days;

  /// The body of `POST /admin/removals`, without the target.
  Map<String, Object> toJson() => {
    'reason': blockReasonValue(reason),
    if (note != null) 'note': note!,
    if (days != null) 'days': days!,
  };

  @override
  bool operator ==(Object other) =>
      other is ModerationChoice && other.reason == reason && other.note == note && other.days == days;

  @override
  int get hashCode => Object.hash(reason, note, days);
}
