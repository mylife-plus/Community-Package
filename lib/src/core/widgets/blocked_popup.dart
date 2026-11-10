import 'package:flutter/material.dart';

import '../../data/models/block_info.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';
import '../theme/community_tokens.dart';
import '../utils/formatters.dart';
import 'community_button.dart';
import 'community_popups.dart';
import 'violation_popup_parts.dart';

/// Shows [BlockedPopup] when [error] says the user is blocked. True when it
/// was shown; otherwise the caller shows its usual message.
Future<bool> showBlockedPopupFor(BuildContext context, AppError error) async {
  final block = blockInfoOf(error);
  if (block == null) return false;
  await showCommunityDialog<void>(
    context,
    horizontalInset: ViolationPopupMetrics.screenInset,
    builder: (_) => BlockedPopup(block: block),
  );
  return true;
}

/// What a blocked user sees when posting: that they are blocked, the rule
/// they broke, until when, and the blocked feedback or comment.
class BlockedPopup extends StatelessWidget {
  const BlockedPopup({super.key, required this.block});

  final BlockInfo block;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reason = block.reason;
    final muted = theme.textTheme.bodyMedium?.copyWith(fontSize: 14, color: CommunityColors.muted(context));
    final body = theme.textTheme.bodyLarge?.copyWith(fontSize: 16, color: scheme.onSurface);
    return SingleChildScrollView(
      padding: ViolationPopupMetrics.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ViolationTitle(title: l.blockedTitle),
          const SizedBox(height: ViolationPopupMetrics.titleGap),
          if (reason != null) ...[
            Text(l.blockedReason, style: muted),
            const SizedBox(height: 2),
            Text(blockReasonLabel(l, reason), style: body),
            const SizedBox(height: 12),
          ],
          Text(l.blockedUntil, style: muted),
          const SizedBox(height: 2),
          Text(_formatUntil(context), style: body),
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border.all(color: CommunityColors.border(context)),
              borderRadius: BorderRadius.circular(CommunityTokens.cardRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    block.targetType == BlockTarget.feedback
                        ? l.blockedFeedback(block.feedbackNumber)
                        : l.blockedComment(block.feedbackNumber),
                    style: muted,
                  ),
                  const SizedBox(height: 6),
                  Text(block.targetText, style: body),
                ],
              ),
            ),
          ),
          const SizedBox(height: ViolationPopupMetrics.buttonsGap),
          Center(child: CommunityButton(label: l.close, onPressed: () => closePopup(context))),
        ],
      ),
    );
  }

  /// The end of the block in the phone's time zone, with the host's date
  /// and time format (MaterialLocalizations).
  String _formatUntil(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final local = block.until.toLocal();
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    // The full date, because a block can end next year (formatMediumDate
    // has no year).
    return '${material.formatFullDate(local)}, $time';
  }
}
