import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/state/loading_state.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/models/feedback_query.dart';
import '../../../data/models/identity.dart';
import '../../../data/models/my_comment.dart';
import '../../../data/repositories/comment_repository.dart';
import '../../../data/repositories/feedback_repository.dart';
import '../../../data/repositories/identity_repository.dart';
import '../../../data/repositories/me_repository.dart';

/// My History's two lists.
enum MyHistoryView { feedback, comments }

/// State of a feedback list and its toolbar: All Feedback, or My History
/// ([FeedbackScope.mine]). Data arrives through the repository streams.
/// My History also lists the user's own comments ([MyHistoryView.comments]),
/// asked from the server each time; the search applies to both lists.
class FeedbackListController extends GetxController {
  FeedbackListController(
    this._repository, {
    this.scope = FeedbackScope.all,
    MeRepository? me,
    IdentityRepository? identity,
    CommentRepository? comments,
  }) : _me = me,
       _identity = identity,
       _comments = comments,
       query = FeedbackQuery(scope: scope);

  /// Not tuned yet: the pause in typing before a search runs.
  static const searchDelay = Duration(milliseconds: 400);

  /// Longest search text; the backend allows the same.
  static const maxSearchLength = 100;

  final FeedbackRepository _repository;
  final MeRepository? _me;
  final IdentityRepository? _identity;
  final CommentRepository? _comments;

  /// Which feedback the list shows. Fixed for the screen's life.
  final FeedbackScope scope;

  StreamSubscription<FeedbackList>? _listSubscription;
  StreamSubscription<Set<int>>? _unreadSubscription;
  StreamSubscription<Identity>? _identitySubscription;
  StreamSubscription<FeedbackItem>? _createdSubscription;
  StreamSubscription<bool>? _reachableSubscription;
  Timer? _searchTimer;
  bool _closed = false;

  /// While the list changes to another query with the old one still on
  /// screen, the state is [LoadingState.loading] and [items] are the old
  /// list's: the screen dims them (see [isSwitching]).
  LoadingState state = LoadingState.idle;
  List<FeedbackItem> items = const [];
  bool hasMore = false;

  /// The sort, filters and search the list shows (or is loading).
  FeedbackQuery query;

  /// Some of the user's own feedback has news: the dot on the My History
  /// icon (Settings-15).
  bool hasUnread = false;

  /// The user's anonymous ID, once they agreed to the privacy notice. Shown
  /// in the Unlink popup.
  String? anonId;

  /// My History's 🗑: the user has an ID and something to unlink.
  bool get canUnlink =>
      scope == FeedbackScope.mine && anonId != null && (items.isNotEmpty || myComments.isNotEmpty);

  /// My History's switch: the user's feedback or their comments.
  MyHistoryView view = MyHistoryView.feedback;

  /// The user's own comments and replies (My History), every page loaded
  /// so far. While another sort or search loads with the old list still on
  /// screen, [commentsState] is [LoadingState.loading].
  List<MyComment> myComments = const [];
  LoadingState commentsState = LoadingState.idle;
  AppError? commentsError;
  AppError? commentsLoadMoreError;

  /// The comments' order: only [FeedbackSort.newest] or [FeedbackSort.oldest].
  FeedbackSort commentSort = FeedbackSort.newest;

  /// The orders the comments offer.
  static const commentSorts = [FeedbackSort.newest, FeedbackSort.oldest];

  bool get commentsHaveMore => _commentsCursor != null;
  bool get commentsSwitching => commentsState == LoadingState.loading && myComments.isNotEmpty;
  bool get showsComments => scope == FeedbackScope.mine && view == MyHistoryView.comments;

  String? _commentsCursor;

  /// The sort and search [myComments] belong to.
  ({FeedbackSort sort, String search})? _commentsShown;

  /// Counts comment requests, so only the latest one's answer shows.
  int _commentsRequest = 0;

  ({FeedbackSort sort, String search}) get _commentsKey => (sort: commentSort, search: query.search);

  /// The query [items] belong to.
  FeedbackQuery? _shownQuery;

  /// The toolbar shows the search field instead of its buttons.
  bool searchOpen = false;
  final searchController = TextEditingController();

  /// Why the first load failed, while there is nothing to show.
  AppError? error;

  /// Why the last "load more" failed. Shown under the list with a retry.
  AppError? loadMoreError;

  /// True while another query loads with the previous list still on screen.
  bool get isSwitching => state == LoadingState.loading && items.isNotEmpty;

  /// The backend could not be reached.
  bool offline = false;

  /// Saved feedback is on screen while offline. Without any, the screen
  /// shows the full connection message instead.
  bool get showOfflineBar => offline && items.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    _listSubscription = _repository.feedbackListStream.listen(_onList);
    _createdSubscription = _repository.createdStream.listen(_onCreated);
    _reachableSubscription = _repository.reachableStream.listen(_onReachable);
    offline = !_repository.reachable;
    final me = _me;
    if (me != null) {
      hasUnread = me.numbers.isNotEmpty;
      _unreadSubscription = me.unreadStream.listen(_onUnread);
    }
    final identity = _identity;
    if (identity != null) {
      _identitySubscription = identity.identityStream.listen(_onIdentity);
      unawaited(identity.requestAnonId().then(_onAnonId));
    }
    _refreshUnread();
    load();
    if (_hasComments) loadComments();
  }

  @override
  void onClose() {
    _closed = true;
    _searchTimer?.cancel();
    _listSubscription?.cancel();
    _createdSubscription?.cancel();
    _reachableSubscription?.cancel();
    _unreadSubscription?.cancel();
    _identitySubscription?.cancel();
    searchController.dispose();
    super.onClose();
  }

  /// First load, a change of query, and the retry after an error.
  Future<void> load() async {
    final requested = query;
    if (_shownQuery != requested || items.isEmpty) {
      state = LoadingState.loading;
      error = null;
      loadMoreError = null;
      update();
    }
    try {
      await _repository.getFeedbackList(query: requested);
    } on AppError catch (e) {
      if (_closed || query != requested) return;
      if (_shownQuery == requested && items.isNotEmpty) return;
      items = const [];
      _shownQuery = null;
      error = e;
      state = LoadingState.error;
      update();
    }
  }

  /// Pull-to-refresh. Returns the error to tell the user about, if any; the
  /// list on screen stays as it was.
  Future<AppError?> refreshList() async {
    _refreshUnread();
    if (showsComments) return _fetchComments(quiet: true);
    try {
      await _repository.getFeedbackList(query: query, forceRefresh: true);
      return null;
    } on AppError catch (e) {
      return e;
    }
  }

  /// Infinite scroll, and the retry after a failed page: loads the next page
  /// when there is one.
  Future<void> loadMore() async {
    if (!hasMore || state != LoadingState.success) return;
    final requested = query;
    state = LoadingState.loadingMore;
    loadMoreError = null;
    update();
    try {
      await _repository.loadMore(query: requested);
    } on AppError catch (e) {
      if (query == requested) loadMoreError = e;
    }
    if (_closed) return;
    if (state == LoadingState.loadingMore) state = LoadingState.success;
    update();
  }

  /// My History's switch.
  void showView(MyHistoryView next) {
    if (_closed || next == view) return;
    view = next;
    if (next == MyHistoryView.comments && (_commentsShown != _commentsKey || commentsState == LoadingState.error)) {
      loadComments();
    }
    update();
  }

  /// First load of the user's comments, a change of sort or search, and
  /// the retry after an error.
  Future<void> loadComments() => _fetchComments(quiet: false);

  /// Back from a feedback opened from My History: the user may have
  /// written, changed or deleted comments there.
  Future<void> reloadCommentsQuietly() async {
    if (_hasComments) await _fetchComments(quiet: true);
  }

  /// Infinite scroll of the comments, and the retry after a failed page.
  Future<void> loadMoreComments() async {
    final me = _me;
    final cursor = _commentsCursor;
    if (me == null || cursor == null || commentsState != LoadingState.success) return;
    final request = _commentsRequest;
    final key = _commentsKey;
    commentsState = LoadingState.loadingMore;
    commentsLoadMoreError = null;
    update();
    try {
      final page = await me.getMyComments(sort: _myCommentSort(key.sort), search: key.search, cursor: cursor);
      if (_closed || request != _commentsRequest) return;
      myComments = [...myComments, ...page.items];
      _commentsCursor = page.nextCursor;
    } on AppError catch (e) {
      if (_closed || request != _commentsRequest) return;
      commentsLoadMoreError = e;
    }
    commentsState = LoadingState.success;
    update();
  }

  void setCommentSort(FeedbackSort sort) {
    if (_closed || sort == commentSort) return;
    commentSort = sort;
    loadComments();
  }

  bool get _hasComments => scope == FeedbackScope.mine && _me != null;

  static MyCommentSort _myCommentSort(FeedbackSort sort) =>
      sort == FeedbackSort.oldest ? MyCommentSort.oldest : MyCommentSort.newest;

  /// Loads the first page of the comments for the current sort and search.
  /// [quiet] keeps what is on screen while it loads and after a failure,
  /// and returns the error to tell the user about.
  Future<AppError?> _fetchComments({required bool quiet}) async {
    final me = _me;
    if (me == null || scope != FeedbackScope.mine) return null;
    final key = _commentsKey;
    final request = ++_commentsRequest;
    if (!quiet && (_commentsShown != key || myComments.isEmpty)) {
      commentsState = LoadingState.loading;
      commentsError = null;
      commentsLoadMoreError = null;
      update();
    }
    try {
      final page = await me.getMyComments(sort: _myCommentSort(key.sort), search: key.search);
      if (_closed || request != _commentsRequest) return null;
      myComments = page.items;
      _commentsCursor = page.nextCursor;
      _commentsShown = key;
      commentsError = null;
      commentsLoadMoreError = null;
      commentsState = myComments.isEmpty ? LoadingState.empty : LoadingState.success;
      update();
      return null;
    } on AppError catch (e) {
      if (_closed || request != _commentsRequest) return null;
      // A quiet reload keeps what is on screen.
      if (quiet && commentsState != LoadingState.loading) return e;
      if (_commentsShown == key && myComments.isNotEmpty) {
        commentsState = LoadingState.success;
      } else {
        myComments = const [];
        _commentsShown = null;
        _commentsCursor = null;
        commentsError = e;
        commentsState = LoadingState.error;
      }
      update();
      return quiet ? e : null;
    }
  }

  void setSort(FeedbackSort sort) => _show(query.copyWith(sort: sort));

  void toggleType(FeedbackType type) => _show(
    query.copyWith(types: _toggled(query.types, type)),
  );

  void toggleStatus(FeedbackStatus status) => _show(
    query.copyWith(statuses: _toggled(query.statuses, status)),
  );

  void resetFilter() => _show(query.copyWith(types: const {}, statuses: const {}));

  void openSearch() {
    if (searchOpen) return;
    searchOpen = true;
    update();
  }

  /// The ✗ of the search field: closes it and shows the list without a search.
  void closeSearch() {
    _searchTimer?.cancel();
    searchController.clear();
    searchOpen = false;
    update();
    _show(query.copyWith(search: ''));
  }

  /// Typing in the search field: searches once typing pauses.
  void onSearchChanged(String _) {
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDelay, searchNow);
  }

  /// The keyboard's search key, and the end of a typing pause.
  void searchNow() {
    _searchTimer?.cancel();
    if (_closed) return;
    _show(query.copyWith(search: searchController.text.trim()));
  }

  /// The "clear" button when nothing matches: no search, no filter.
  void clearSearchAndFilter() {
    _searchTimer?.cancel();
    searchController.clear();
    searchOpen = false;
    _show(query.copyWith(search: '', types: const {}, statuses: const {}));
    update();
  }

  /// Hearts [item] or takes the heart back. Returns the error to tell the
  /// user about, if any; the heart is back as it was by then.
  Future<AppError?> toggleReaction(FeedbackItem item) async {
    try {
      await _repository.setReaction(item, on: !item.reacted);
      return null;
    } on AppError catch (e) {
      return e;
    }
  }

  /// Unlinks the user's ID from all their feedback, comments and hearts in
  /// this app (My History's 🗑). The content stays, so every saved list
  /// and comment is dropped, and this list loads again, empty. Returns the
  /// error to tell the user about, if any.
  Future<AppError?> unlink() async {
    final me = _me;
    if (me == null) return null;
    try {
      await me.unlink();
    } on AppError catch (e) {
      return e;
    }
    await _repository.clearCache();
    _comments?.clearCache();
    if (_closed) return null;
    items = const [];
    _shownQuery = null;
    load();
    myComments = const [];
    _commentsShown = null;
    _commentsCursor = null;
    if (_hasComments) loadComments();
    return null;
  }

  /// The dots follow the list: All Feedback (the My History icon) and My
  /// History ask the server again when they open and on pull-to-refresh.
  void _refreshUnread() {
    if (scope == FeedbackScope.progress) return;
    final me = _me;
    if (me != null) unawaited(me.refresh());
  }

  void _onUnread(Set<int> numbers) {
    if (_closed) return;
    hasUnread = numbers.isNotEmpty;
    update();
  }

  void _onIdentity(Identity identity) => _onAnonId(identity.anonId);

  void _onAnonId(String? id) {
    if (_closed || id == anonId) return;
    anonId = id;
    update();
  }

  void _show(FeedbackQuery next) {
    if (_closed || next == query) return;
    final searchChanged = next.search != query.search;
    query = next;
    load();
    if (searchChanged && _hasComments) loadComments();
  }

  void _onReachable(bool reachable) {
    if (_closed) return;
    offline = !reachable;
    update();
  }

  /// A post drops every list but All Feedback's default one, which gets
  /// the post on top; My History loads again to show it.
  void _onCreated(FeedbackItem _) {
    if (_closed || (scope == FeedbackScope.all && query.isScopeDefault)) return;
    _searchTimer?.cancel();
    searchController.clear();
    searchOpen = false;
    final searchChanged = query.search.isNotEmpty;
    query = FeedbackQuery(scope: scope);
    load();
    if (searchChanged && _hasComments) loadComments();
  }

  void _onList(FeedbackList list) {
    if (_closed || list.query != query) return;
    items = list.page.items;
    _shownQuery = list.query;
    hasMore = list.page.nextCursor != null;
    error = null;
    if (state != LoadingState.loadingMore) {
      state = items.isEmpty ? LoadingState.empty : LoadingState.success;
    }
    update();
  }

  static Set<T> _toggled<T>(Set<T> values, T value) =>
      values.contains(value) ? ({...values}..remove(value)) : {...values, value};
}
