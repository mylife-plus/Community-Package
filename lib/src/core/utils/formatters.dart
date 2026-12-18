import '../../data/models/block_info.dart';
import '../../data/models/comment_query.dart';
import '../../data/models/feedback_item.dart';
import '../../data/models/feedback_query.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';

/// Short age such as `3d ago`, from [time] to [now].
String formatAge(CommunityLocalizations l, DateTime time, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(time);
  if (diff.inMinutes < 1) return l.justNow;
  if (diff.inHours < 1) return l.minutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return l.hoursAgo(diff.inHours);
  if (diff.inDays < 60) return l.daysAgo(diff.inDays);
  if (diff.inDays < 365) return l.monthsAgo(diff.inDays ~/ 30);
  return l.yearsAgo(diff.inDays ~/ 365);
}

/// How long a block that ends at [until] still lasts, from [now] (the
/// current time by default), rounded up: whole days from one day on, whole
/// hours under a day (24 of them read "1 day"), whole minutes under an
/// hour, and at least one minute ("2 days", "1 day", "5 hours", "1 minute").
String formatBlockLeft(CommunityLocalizations l, DateTime until, {DateTime? now}) {
  final left = until.difference(now ?? DateTime.now()).inMicroseconds;
  const day = Duration.microsecondsPerDay;
  const hour = Duration.microsecondsPerHour;
  const minute = Duration.microsecondsPerMinute;
  if (left >= day) return l.blockDays(_ceilDiv(left, day));
  if (left >= hour) {
    final hours = _ceilDiv(left, hour);
    // Rounded up to a whole day: "1 day", not "24 hours".
    return hours == 24 ? l.blockDays(1) : l.blockHours(hours);
  }
  return l.blockMinutes(left <= 0 ? 1 : _ceilDiv(left, minute));
}

/// [a] / [b] rounded up, for positive numbers.
int _ceilDiv(int a, int b) => (a + b - 1) ~/ b;

/// Age of a calendar [day] that has no time, such as a cost the admin
/// added: `today`, then whole days, months and years, like [formatAge].
String formatDayAge(CommunityLocalizations l, DateTime day, {DateTime? now}) {
  final today = now ?? DateTime.now();
  // Calendar days, by UTC dates so a daylight saving change counts as one.
  final days = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(day.year, day.month, day.day))
      .inDays;
  if (days < 1) return l.today;
  if (days < 60) return l.daysAgo(days);
  if (days < 365) return l.monthsAgo(days ~/ 30);
  return l.yearsAgo(days ~/ 365);
}

/// The symbol shown after an amount in [currency], a lowercase ISO code
/// from the backend: `$`, `€`, or the code in capitals for any other.
String currencySymbol(String currency) => switch (currency.toLowerCase()) {
  'usd' => '\$',
  'eur' => '€',
  final other => other.toUpperCase(),
};

/// An amount from cents in [currency]: `50` for whole units, `12.50`
/// otherwise, with the symbol, for example `50 $` or `12,50 €`.
String formatAmount(CommunityLocalizations l, int cents, String currency) {
  final whole = cents ~/ 100;
  final rest = cents % 100;
  final amount = rest == 0 ? '$whole' : '$whole.${rest.toString().padLeft(2, '0')}';
  return l.costAmount(amount, currencySymbol(currency));
}

/// The message the user sees for [error].
String errorMessage(CommunityLocalizations l, AppError error) {
  switch (error.type) {
    case AppErrorType.offline:
      return l.errorOffline;
    case AppErrorType.network:
      return l.errorNetwork;
    case AppErrorType.server:
      return l.errorServer;
    case AppErrorType.storage:
      return l.errorStorage;
    case AppErrorType.rateLimited:
    // Only when the limit's details can't be read; otherwise the screen
    // shows the daily limit popup.
    case AppErrorType.dailyLimit:
      return l.errorRateLimited;
    case AppErrorType.badRequest:
      final max = error.details?['maxLength'];
      if (max is int) return l.errorTooLong(max);
      return error.details?['field'] == 'author' ? l.blockNoAuthor : l.errorGeneric;
    case AppErrorType.unauthorized:
      return l.adminLoginExpired;
    case AppErrorType.blocked:
      return l.blockedTitle;
    case AppErrorType.forbidden:
      return error.details?['field'] == 'status' ? l.feedbackKept : l.errorGeneric;
    case AppErrorType.notFound:
      return l.errorGeneric;
  }
}

/// The name of [type], for example `Improvement`.
String feedbackTypeLabel(CommunityLocalizations l, FeedbackType type) {
  switch (type) {
    case FeedbackType.improvement:
      return l.typeImprovement;
    case FeedbackType.problem:
      return l.typeProblem;
    case FeedbackType.idea:
      return l.typeIdea;
  }
}

/// The Edit sheet's title for feedback of [type], for example "edit Problem".
String editFeedbackTitle(CommunityLocalizations l, FeedbackType type) {
  switch (type) {
    case FeedbackType.improvement:
      return l.editImprovementTitle;
    case FeedbackType.problem:
      return l.editProblemTitle;
    case FeedbackType.idea:
      return l.editIdeaTitle;
  }
}

/// The name of [status], for example `in progress`.
String feedbackStatusLabel(CommunityLocalizations l, FeedbackStatus status) {
  switch (status) {
    case FeedbackStatus.planned:
      return l.statusPlanned;
    case FeedbackStatus.inProgress:
      return l.statusInProgress;
    case FeedbackStatus.done:
      return l.statusDone;
  }
}

/// The name of a sort option, for example `Most hearts`.
String feedbackSortLabel(CommunityLocalizations l, FeedbackSort sort) {
  switch (sort) {
    case FeedbackSort.newest:
      return l.sortNewest;
    case FeedbackSort.oldest:
      return l.sortOldest;
    case FeedbackSort.reactions:
      return l.sortReactions;
    case FeedbackSort.comments:
      return l.sortComments;
  }
}

/// Between the names of a saved screen path:
/// `Inventory > Sell Items > Add Items`.
const screenPathSeparator = ' > ';

/// A saved screen path as shown: `Inventory → Sell Items → Add Items`.
String formatScreenPath(String saved, {List<String> Function(List<String> names)? labels}) {
  final names = saved.split(screenPathSeparator);
  return (labels?.call(names) ?? names).join(' → ');
}

/// Path names, as shown: `Inventory → Sell Items`.
String formatScreenNames(List<String> names) => names.join(' → ');

/// The name of a comment sort option, for example `Most replies`.
String commentSortLabel(CommunityLocalizations l, CommentSort sort) {
  switch (sort) {
    case CommentSort.newest:
      return l.sortNewest;
    case CommentSort.oldest:
      return l.sortOldest;
    case CommentSort.replies:
      return l.sortReplies;
  }
}

/// The name of a comment filter, for example `Mine`.
String commentFilterLabel(CommunityLocalizations l, CommentFilter filter) {
  switch (filter) {
    case CommentFilter.mine:
      return l.filterMine;
    case CommentFilter.admin:
      return l.filterAdmin;
  }
}

/// The name of the rule [reason] names, for example "Unrelated content".
String blockReasonLabel(CommunityLocalizations l, BlockReason reason) {
  switch (reason) {
    case BlockReason.privateInfo:
      return l.violationPrivateInfo;
    case BlockReason.unrelated:
      return l.violationUnrelated;
    case BlockReason.hate:
      return l.violationHate;
  }
}
