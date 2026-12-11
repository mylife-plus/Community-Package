import 'package:freezed_annotation/freezed_annotation.dart';

import 'feedback_item.dart';

part 'my_comment.freezed.dart';
part 'my_comment.g.dart';

/// The orders My History's comments can be sorted in.
enum MyCommentSort { newest, oldest }

/// One of the user's own comments or replies, for My History, with the
/// feedback it is on.
@freezed
abstract class MyComment with _$MyComment {
  const factory MyComment({
    required int id,

    /// The top-level comment this replies to. Null for a top-level comment.
    int? parentId,
    required String text,
    @Default(false) bool edited,
    required DateTime createdAt,
    required FeedbackItem feedback,
  }) = _MyComment;

  factory MyComment.fromJson(Map<String, dynamic> json) => _$MyCommentFromJson(json);
}

/// A page of the user's own comments, or every page loaded so far.
@freezed
abstract class MyCommentPage with _$MyCommentPage {
  const factory MyCommentPage({
    required List<MyComment> items,

    /// Pass back as `?cursor=` for the next page. Null on the last page.
    String? nextCursor,
  }) = _MyCommentPage;

  factory MyCommentPage.fromJson(Map<String, dynamic> json) => _$MyCommentPageFromJson(json);
}
