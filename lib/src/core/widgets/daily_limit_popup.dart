import 'package:flutter/material.dart';

import '../../data/models/daily_limit.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';
import 'community_popups.dart';
import 'refresh_buttons.dart';

/// Shows [DailyLimitPopup] when [error] is the daily post limit. True when
/// it was shown; otherwise the caller shows its usual message. Whatever the
/// user typed stays where it was. [now] is for tests (see
/// [DailyLimitPopup.now]).
Future<bool> showDailyLimitFor(BuildContext context, AppError error, {DateTime? now}) async {
  final limit = dailyLimitOf(error);
  if (limit == null) return false;
  await showCommunityDialog<void>(context, id: 'daily limit', builder: (_) => DailyLimitPopup(limit: limit, now: now));
  return true;
}

/// What a user sees after a new feedback, comment or reply over the daily
/// limit: how many posts a day are allowed and when the next one fits, in
/// the phone's time, today or tomorrow. OK closes it.
class DailyLimitPopup extends StatelessWidget {
  const DailyLimitPopup({super.key, required this.limit, this.now});

  final DailyLimit limit;

  /// The time the popup counts today from; the phone's clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Scrolls when the text is taller than the screen allows (large
          // text on a small phone).
          Flexible(
            child: SingleChildScrollView(
              child: Text(
                l.dailyLimitReached(
                  limit.limit,
                  formatTime(context, limit.nextAt),
                  tomorrow: isTomorrow(limit.nextAt, now ?? DateTime.now()),
                ),
                textAlign: TextAlign.center,
                style: RefreshTokens.title(context)?.copyWith(height: RefreshTokens.bodyLineHeight),
              ),
            ),
          ),
          const SizedBox(height: RefreshTokens.sheetPadding),
          RefreshButton(label: l.ok, onPressed: () => closePopup(context)),
        ],
      ),
    );
  }

  /// [time] in the phone's time zone, with the host's time format
  /// (MaterialLocalizations) and the phone's 24-hour setting: "14:30" or
  /// "2:30 PM". The day comes from [isTomorrow].
  static String formatTime(BuildContext context, DateTime time) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  /// Whether [time] falls on a later date than [now] in the phone's time
  /// zone. The next post always fits within 24 hours, so a later date is
  /// tomorrow; an earlier one (a phone clock running ahead) still reads as
  /// today.
  static bool isTomorrow(DateTime time, DateTime now) {
    final t = time.toLocal();
    final n = now.toLocal();
    return DateTime(t.year, t.month, t.day).isAfter(DateTime(n.year, n.month, n.day));
  }
}
