import 'package:freezed_annotation/freezed_annotation.dart';

import 'feedback_item.dart';

part 'feedback_query.freezed.dart';

/// The orders a feedback list can be sorted in.
enum FeedbackSort { newest, oldest, reactions, comments }

/// Which feedback a list is about: everything (All Feedback), the user's
/// own (My History), or feedback with a status (Follow the Progress).
enum FeedbackScope { all, mine, progress }

/// What a feedback list shows: its sort, filters and search text.
@freezed
abstract class FeedbackQuery with _$FeedbackQuery {
  const FeedbackQuery._();

  const factory FeedbackQuery({
    /// Which feedback the list is about; the toolbar narrows it further.
    @Default(FeedbackScope.all) FeedbackScope scope,

    @Default(FeedbackSort.newest) FeedbackSort sort,

    /// Empty means every type.
    @Default(<FeedbackType>{}) Set<FeedbackType> types,

    /// Empty means any status, including none.
    @Default(<FeedbackStatus>{}) Set<FeedbackStatus> statuses,

    /// Trimmed. Empty means no search.
    @Default('') String search,
  }) = _FeedbackQuery;

  /// All Feedback, newest first, no filter, no search: the list as it
  /// opens, the only one kept on disk.
  bool get isDefault => this == const FeedbackQuery();

  /// Newest first, no filter, no search, in this [scope]: the list as its
  /// screen opens.
  bool get isScopeDefault => this == FeedbackQuery(scope: scope);

  bool get hasFilter => types.isNotEmpty || statuses.isNotEmpty;

  /// The list request's query parameters. Values in a fixed order, so the
  /// same query always makes the same request.
  Map<String, String?> toQueryParameters() => {
    if (scope == FeedbackScope.mine) 'mine': '1',
    if (scope == FeedbackScope.progress) 'progress': '1',
    if (sort != FeedbackSort.newest) 'sort': sort.name,
    if (types.isNotEmpty)
      'type': FeedbackType.values.where(types.contains).map((t) => t.name).join(','),
    if (statuses.isNotEmpty)
      'status': FeedbackStatus.values.where(statuses.contains).map(_statusParam).join(','),
    if (search.isNotEmpty) 'q': search,
  };

  static String _statusParam(FeedbackStatus status) => switch (status) {
    FeedbackStatus.planned => 'planned',
    FeedbackStatus.inProgress => 'in_progress',
    FeedbackStatus.done => 'done',
  };
}

/// Every page of [query] loaded so far, as published on the list stream.
class FeedbackList {
  const FeedbackList(this.query, this.page);

  final FeedbackQuery query;
  final FeedbackPage page;
}
