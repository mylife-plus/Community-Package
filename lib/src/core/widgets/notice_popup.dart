import 'package:flutter/material.dart';

import '../../data/models/block_info.dart';
import '../../data/models/moderation_notice.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';
import '../utils/formatters.dart';
import 'community_popups.dart';
import 'refresh_buttons.dart';
import 'violation_popup_parts.dart';

/// Shows [NoticePopup] when [error] says the user is blocked: the notice of
/// the deletion that came with the block. True when it was shown;
/// otherwise the caller shows its usual message. The server counts that
/// notice as seen when it refuses.
Future<bool> showBlockedNoticeFor(BuildContext context, AppError error) async {
  final notice = blockedNoticeOf(error);
  if (notice == null) return false;
  await showCommunityDialog<void>(context, id: (NoticePopup, notice.id), builder: (_) => NoticePopup(notice: notice));
  return true;
}

/// Shows [notices] one after another, oldest first, as the community
/// screens open. Closing one marks it seen with [markSeen], so it doesn't
/// show again.
Future<void> showNotices(
  BuildContext context,
  List<ModerationNotice> notices, {
  required Future<void> Function(int id) markSeen,
}) async {
  for (final notice in notices) {
    if (!context.mounted) return;
    await showCommunityDialog<void>(context, id: (NoticePopup, notice.id), builder: (_) => NoticePopup(notice: notice));
    final id = notice.id;
    if (id != null) await markSeen(id);
  }
}

/// What an author sees after the admin deleted their feedback or comment
/// for breaking a rule: the rule, the admin's note, until when they are
/// blocked (if they are), and the deleted feedback or comment. Shown once
/// when the community screens open, and again on each post, comment or
/// heart while the block lasts.
class NoticePopup extends StatelessWidget {
  const NoticePopup({super.key, required this.notice});

  final ModerationNotice notice;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final sheet = RefreshColors.sheet(context);
    final card = RefreshColors.card(context);
    final reason = notice.reason;
    final note = notice.note;
    final until = notice.until;
    final label = RefreshTokens.meta(context, on: sheet);
    final value = RefreshTokens.body(context);
    final rows = [
      if (reason != null) (l.blockedReason, blockReasonLabel(l, reason)),
      if (note != null) (l.noticeNote, note),
      if (until != null) (l.blockedUntil, _formatUntil(context, until)),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ViolationTitle(title: l.noticeTitle),
          const SizedBox(height: RefreshTokens.sheetPadding),
          for (final (i, (name, text)) in rows.indexed) ...[
            if (i > 0) const SizedBox(height: RefreshTokens.cardGap),
            Text(name, style: label),
            const SizedBox(height: _labelGap),
            Text(text, style: value),
          ],
          if (rows.isNotEmpty) const SizedBox(height: RefreshTokens.cardPadding),
          DecoratedBox(
            decoration: BoxDecoration(
              color: card,
              border: Border.all(color: RefreshColors.faintBorder(context)),
              borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(RefreshTokens.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.targetType == BlockTarget.feedback
                        ? l.blockedFeedback(notice.feedbackNumber)
                        : l.blockedComment(notice.feedbackNumber),
                    style: RefreshTokens.meta(context, on: card),
                  ),
                  const SizedBox(height: 8),
                  Text(notice.targetText, style: value),
                ],
              ),
            ),
          ),
          const SizedBox(height: RefreshTokens.sheetPadding),
          RefreshButton(label: l.ok, onPressed: () => closePopup(context)),
        ],
      ),
    );
  }

  static const _labelGap = 4.0;

  /// The end of the block in the phone's time zone, with the host's date
  /// and time format (MaterialLocalizations).
  static String _formatUntil(BuildContext context, DateTime until) {
    final material = MaterialLocalizations.of(context);
    final local = until.toLocal();
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    // The full date, because a block can end next year (formatMediumDate
    // has no year).
    return '${material.formatFullDate(local)}, $time';
  }
}
