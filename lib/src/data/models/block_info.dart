import 'package:json_annotation/json_annotation.dart';

/// The community rules the admin can name when deleting a post or comment.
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

/// What the admin deleted: a feedback or a comment.
enum BlockTarget { feedback, comment }
