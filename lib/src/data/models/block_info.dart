import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../core/errors/app_error.dart';

part 'block_info.freezed.dart';
part 'block_info.g.dart';

/// The community rules the admin can name when blocking a user.
enum BlockReason {
  @JsonValue('private_info')
  privateInfo,
  unrelated,
  hate,
}

/// The wire value of [reason], as the backend expects it.
String blockReasonValue(BlockReason reason) => switch (reason) {
  BlockReason.privateInfo => 'private_info',
  BlockReason.unrelated => 'unrelated',
  BlockReason.hate => 'hate',
};

/// What was blocked: a feedback or a comment.
enum BlockTarget { feedback, comment }

/// Why the user can't post, from a `blocked` error: the rule, until when,
/// and the blocked feedback or comment as it read. Never carries an ID of
/// the user.
@freezed
abstract class BlockInfo with _$BlockInfo {
  const factory BlockInfo({
    /// Null for a rule this version of the package doesn't know yet.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) BlockReason? reason,
    required DateTime until,
    required BlockTarget targetType,
    required String targetText,

    /// The blocked feedback's number, or the number of the feedback the
    /// blocked comment was on.
    required int feedbackNumber,
  }) = _BlockInfo;

  factory BlockInfo.fromJson(Map<String, dynamic> json) => _$BlockInfoFromJson(json);
}

/// The block behind [error], or null when [error] is not `blocked` or its
/// details can't be read (the caller then shows its usual message).
BlockInfo? blockInfoOf(AppError error) {
  final details = error.details;
  if (error.type != AppErrorType.blocked || details == null) return null;
  try {
    return BlockInfo.fromJson(details);
  } on Object catch (e) {
    // fromJson throws TypeError or FormatException for unexpected shapes.
    debugPrint('community: unreadable block details: $e');
    return null;
  }
}
