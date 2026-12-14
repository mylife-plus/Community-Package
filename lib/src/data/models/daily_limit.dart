import 'package:flutter/foundation.dart';

import '../../core/errors/app_error.dart';

/// The daily post limit's refusal: the user already posted [limit] new
/// feedback, comments and replies in this app in the last 24 hours, and the
/// next one fits at [nextAt].
@immutable
class DailyLimit {
  const DailyLimit({required this.limit, required this.nextAt});

  /// New posts allowed in any 24 hours.
  final int limit;

  /// When the next post fits, in UTC.
  final DateTime nextAt;

  @override
  bool operator ==(Object other) => other is DailyLimit && other.limit == limit && other.nextAt == nextAt;

  @override
  int get hashCode => Object.hash(limit, nextAt);
}

/// The daily limit behind [error], or null when [error] is something else
/// or its details can't be read (the caller then shows its usual message).
DailyLimit? dailyLimitOf(AppError error) {
  final details = error.details;
  if (error.type != AppErrorType.dailyLimit || details == null) return null;
  final limit = details['limit'];
  final nextAt = details['nextAt'];
  if (limit is! int || limit < 1 || nextAt is! String) return null;
  final at = DateTime.tryParse(nextAt);
  if (at == null) return null;
  return DailyLimit(limit: limit, nextAt: at.toUtc());
}
