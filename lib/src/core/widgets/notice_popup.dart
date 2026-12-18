import 'package:flutter/material.dart';

import '../../data/models/block_info.dart';
import '../../data/models/feedback_item.dart';
import '../../data/models/moderation_notice.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';
import '../utils/formatters.dart';
import 'community_popups.dart';
import 'emoji_text.dart';
import 'feedback_card.dart';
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
///
/// The deleted feedback or comment shows as it looked, as its card without
/// the comments and hearts: the type (💬 for a comment) and the number of
/// the feedback at the top left, when it was posted at the top right, and
/// the text, a Problem with its screen and steps.
class NoticePopup extends StatelessWidget {
  const NoticePopup({super.key, required this.notice, this.now});

  final ModerationNotice notice;

  /// For tests. Defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final sheet = RefreshColors.sheet(context);
    final reason = notice.reason;
    final note = notice.note;
    final until = notice.until;
    final label = RefreshTokens.meta(context, on: sheet);
    final value = RefreshTokens.body(context);
    // A label, then its value; the block the other way round: how long it
    // still lasts, then the exact end below it.
    final rows = [
      if (reason != null) (l.blockedReason, blockReasonLabel(l, reason)),
      if (note != null) (l.noticeNote, note),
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
          if (until != null) ...[
            if (rows.isNotEmpty) const SizedBox(height: RefreshTokens.cardGap),
            Text(l.blockedFor(formatBlockLeft(l, until, now: now)), style: value),
            const SizedBox(height: _labelGap),
            Text(_formatUntil(context, until), style: label),
          ],
          if (rows.isNotEmpty || until != null) const SizedBox(height: RefreshTokens.cardGap),
          Text(
            notice.targetType == BlockTarget.feedback
                ? l.blockedFeedback(notice.feedbackNumber)
                : l.blockedComment(notice.feedbackNumber),
            style: label,
          ),
          const SizedBox(height: _cardLabelGap),
          _DeletedCard(notice: notice, now: now),
          const SizedBox(height: RefreshTokens.sheetPadding),
          RefreshButton(label: l.ok, onPressed: () => closePopup(context)),
        ],
      ),
    );
  }

  static const _labelGap = 4.0;

  /// Between the label above the card and the card.
  static const _cardLabelGap = 8.0;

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

/// The deleted feedback or comment in its card. Notices from before the
/// backend kept the type and the posting time show only the text.
class _DeletedCard extends StatelessWidget {
  const _DeletedCard({required this.notice, this.now});

  final ModerationNotice notice;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final postedAt = notice.postedAt;
    final type = notice.feedbackType;
    if (postedAt != null && notice.targetType == BlockTarget.feedback && type != null) {
      return FeedbackCard(
        item: FeedbackItem(
          number: notice.feedbackNumber,
          type: type,
          text: notice.targetText,
          lang: '',
          description: notice.description,
          steps: notice.steps,
          screenPath: notice.screenPath,
          osVersion: notice.osVersion,
          appVersion: notice.appVersion,
          deviceModel: notice.deviceModel,
          createdAt: postedAt,
          updatedAt: postedAt,
        ),
        showCounts: false,
        now: now,
      );
    }
    final l = CommunityLocalizations.of(context);
    final card = RefreshColors.card(context);
    final meta = RefreshTokens.meta(context, on: card);
    final isComment = notice.targetType == BlockTarget.comment;
    // A comment's card as in My History: 💬 and the number of the feedback
    // it was on, and when it was posted.
    final top = postedAt == null
        ? null
        : SizedBox(
            height: RefreshTokens.minTarget,
            child: Row(
              children: [
                EmojiText(isComment ? '💬' : '✍️', size: 20),
                const SizedBox(width: 8),
                Text('#${notice.feedbackNumber}', style: meta?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(formatAge(l, postedAt, now: now), style: meta),
              ],
            ),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card,
        border: Border.all(color: RefreshColors.faintBorder(context)),
        borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          RefreshTokens.cardPadding,
          top == null ? RefreshTokens.cardPadding : 0,
          RefreshTokens.cardPadding,
          RefreshTokens.cardPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [if (top != null) top, Text(notice.targetText, style: RefreshTokens.body(context))],
        ),
      ),
    );
  }
}
