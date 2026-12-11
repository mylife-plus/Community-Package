import 'package:freezed_annotation/freezed_annotation.dart';

part 'feedback_item.freezed.dart';
part 'feedback_item.g.dart';

/// The currency of costs and tips when the backend doesn't say (older
/// backends and saved answers): a lowercase ISO code, as the backend sends it.
const defaultCurrency = 'usd';

enum FeedbackType { improvement, problem, idea }

enum FeedbackStatus {
  planned,
  @JsonValue('in_progress')
  inProgress,
  done,
}

/// One feedback post, as the list and detail screens see it.
@freezed
abstract class FeedbackItem with _$FeedbackItem {
  const factory FeedbackItem({
    /// Per-app number, shown as #21.
    required int number,
    required FeedbackType type,
    required String text,

    /// The author's app language.
    required String lang,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FeedbackStatus? status,
    int? costCents,

    /// The currency of [costCents], the backend's one currency.
    @Default(defaultCurrency) String currency,
    String? githubUrl,

    /// Problems only, for example `Inventory > Sell Item > Add Item`.
    String? screenPath,

    /// Problems only: steps to reproduce.
    List<String>? steps,

    /// Problems only: what went wrong, if the author said. [text] then
    /// starts with it, followed by the steps.
    String? description,
    String? osVersion,
    String? appVersion,
    String? deviceModel,
    @Default(0) int reactionCount,
    @Default(0) int commentCount,

    /// The current user reacted with a heart.
    @Default(false) bool reacted,

    /// The current user wrote it.
    @Default(false) bool isMine,

    /// Posted while signed in as the admin. The admin can't block it.
    @Default(false) bool isAdmin,

    /// The current user's own feedback has news since they last opened it:
    /// comments from someone else ([unreadComments]) or a new status
    /// ([unreadStatus]). Always false on anyone else's.
    @Default(false) bool unread,
    @Default(false) bool unreadComments,
    @Default(false) bool unreadStatus,
    required DateTime createdAt,
    required DateTime updatedAt,

    /// The texts in the reader's app language. Null shows the original:
    /// the reader's language is the author's, or it isn't translated (yet).
    FeedbackTranslation? translation,

    /// Still being translated on the server. One quiet reload follows.
    @Default(false) bool translationPending,
  }) = _FeedbackItem;

  factory FeedbackItem.fromJson(Map<String, dynamic> json) => _$FeedbackItemFromJson(json);
}

/// A feedback's texts in the reader's app language. For a Problem, the
/// description and each step; any part the server could not translate yet
/// keeps its original.
@freezed
abstract class FeedbackTranslation with _$FeedbackTranslation {
  const factory FeedbackTranslation({
    required String text,

    /// Problems only, when the author gave one.
    String? description,

    /// Problems only.
    List<String>? steps,
  }) = _FeedbackTranslation;

  factory FeedbackTranslation.fromJson(Map<String, dynamic> json) => _$FeedbackTranslationFromJson(json);
}

extension FeedbackItemShown on FeedbackItem {
  /// The item as a reader sees it: in their language when there is a
  /// translation and [original] is false. Only for showing; edits and
  /// requests use the original.
  FeedbackItem shown({bool original = false}) {
    final translation = this.translation;
    if (original || translation == null) return this;
    return copyWith(
      text: translation.text,
      description: translation.description ?? description,
      steps: translation.steps ?? steps,
    );
  }
}

/// A page of feedback, or every page loaded so far.
@freezed
abstract class FeedbackPage with _$FeedbackPage {
  const factory FeedbackPage({
    required List<FeedbackItem> items,

    /// Pass back as `?cursor=` for the next page. Null on the last page.
    String? nextCursor,
  }) = _FeedbackPage;

  factory FeedbackPage.fromJson(Map<String, dynamic> json) => _$FeedbackPageFromJson(json);
}
