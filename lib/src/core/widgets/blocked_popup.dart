import 'package:flutter/material.dart';

import '../../data/models/block_info.dart';
import '../errors/app_error.dart';
import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';
import '../utils/formatters.dart';
import 'community_popups.dart';
import 'refresh_buttons.dart';
import 'violation_popup_parts.dart';

/// Shows [BlockedPopup] when [error] says the user is blocked. True when it
/// was shown; otherwise the caller shows its usual message.
Future<bool> showBlockedPopupFor(BuildContext context, AppError error) async {
  final block = blockInfoOf(error);
  if (block == null) return false;
  await showCommunityDialog<void>(context, builder: (_) => BlockedPopup(block: block));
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
    final sheet = RefreshColors.sheet(context);
    final card = RefreshColors.card(context);
    final reason = block.reason;
    final label = RefreshTokens.meta(context, on: sheet);
    final value = RefreshTokens.body(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ViolationTitle(title: l.blockedTitle),
          const SizedBox(height: RefreshTokens.sheetPadding),
          if (reason != null) ...[
            Text(l.blockedReason, style: label),
            const SizedBox(height: _labelGap),
            Text(blockReasonLabel(l, reason), style: value),
            const SizedBox(height: RefreshTokens.cardGap),
          ],
          Text(l.blockedUntil, style: label),
          const SizedBox(height: _labelGap),
          Text(_formatUntil(context), style: value),
          const SizedBox(height: RefreshTokens.cardPadding),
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
                    block.targetType == BlockTarget.feedback
                        ? l.blockedFeedback(block.feedbackNumber)
                        : l.blockedComment(block.feedbackNumber),
                    style: RefreshTokens.meta(context, on: card),
                  ),
                  const SizedBox(height: 8),
                  Text(block.targetText, style: value),
                ],
              ),
            ),
          ),
          const SizedBox(height: RefreshTokens.sheetPadding),
          RefreshButton(label: l.close, kind: RefreshButtonKind.secondary, onPressed: () => closePopup(context)),
        ],
      ),
    );
  }

  static const _labelGap = 4.0;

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
