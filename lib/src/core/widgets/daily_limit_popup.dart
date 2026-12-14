import 'package:flutter/material.dart';

import '../../data/models/daily_limit.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';
import 'community_popups.dart';
import 'refresh_buttons.dart';

/// Shows [DailyLimitPopup] when [error] is the daily post limit. True when
/// it was shown; otherwise the caller shows its usual message. Whatever the
/// user typed stays where it was.
Future<bool> showDailyLimitFor(BuildContext context, AppError error) async {
  final limit = dailyLimitOf(error);
  if (limit == null) return false;
  await showCommunityDialog<void>(context, builder: (_) => DailyLimitPopup(limit: limit));
  return true;
}

/// What a user sees after a new feedback, comment or reply over the daily
/// limit: how many posts a day are allowed and when the next one fits, in
/// the phone's time. OK closes it.
class DailyLimitPopup extends StatelessWidget {
  const DailyLimitPopup({super.key, required this.limit});

  final DailyLimit limit;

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
                l.dailyLimitReached(limit.limit, formatTime(context, limit.nextAt)),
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
  /// "2:30 PM". The next post always fits within 24 hours, so no date.
  static String formatTime(BuildContext context, DateTime time) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }
}
