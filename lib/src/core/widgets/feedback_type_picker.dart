import 'package:flutter/material.dart';

import '../../data/models/feedback_item.dart';
import '../l10n/community_localizations.dart';
import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';
import '../utils/formatters.dart';
import 'community_menu.dart';
import 'emoji_text.dart';
import 'feedback_card.dart';

/// The closed topic picker: the chosen topic, or "Choose Topic" before one
/// is chosen. Tapping it opens [FeedbackTypeMenu].
class FeedbackTypePill extends StatelessWidget {
  const FeedbackTypePill({super.key, required this.type, required this.onTap});

  final FeedbackType? type;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final chosen = type;
    return _Pill(
      emoji: chosen == null ? null : feedbackTypeEmoji(chosen),
      label: chosen == null ? l.chooseTopic : feedbackTypeLabel(l, chosen),
      onTap: onTap,
    );
  }
}

/// The open topic picker: a "Choose Topic" title row, then one row per type.
/// Tapping the title closes it without a change.
class FeedbackTypeMenu extends StatelessWidget {
  const FeedbackTypeMenu({
    super.key,
    required this.types,
    required this.onSelected,
    required this.onClose,
    this.selected,
  });

  final List<FeedbackType> types;

  /// Ticked in the menu.
  final FeedbackType? selected;
  final ValueChanged<FeedbackType> onSelected;
  final VoidCallback onClose;

  /// The raised menu box (radius 12, a faint edge, a shadow), "Choose
  /// Topic" on top (tapping it closes the menu), then a 48 px row per type
  /// with a tick on the chosen one.
  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return CommunityMenuFrame(
      children: [
        CommunityMenuRow(
          label: Text(l.chooseTopic, style: RefreshTokens.title(context)),
          centered: true,
          onTap: onClose,
        ),
        for (final type in types)
          CommunityMenuRow(
            emoji: feedbackTypeEmoji(type),
            label: Text(feedbackTypeLabel(l, type)),
            selected: type == selected,
            onTap: () => onSelected(type),
          ),
      ],
    );
  }
}

/// The closed picker: on the menu's raised colour, radius 12, a
/// faint edge, 48 high, the topic at the title size.
class _Pill extends StatelessWidget {
  const _Pill({this.emoji, required this.label, required this.onTap});

  final String? emoji;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final emoji = this.emoji;
    final radius = BorderRadius.circular(RefreshTokens.controlRadius);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: CommunityTokens.topicPillMinWidth),
      child: Material(
        color: CommunityMenuFrame.background(context),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: RefreshColors.faintBorder(context))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: RefreshTokens.minTarget),
            padding: const EdgeInsets.symmetric(horizontal: CommunityTokens.menuRowPadding, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (emoji != null) ...[EmojiText(emoji, size: 20), const SizedBox(width: 8)],
                Flexible(
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: RefreshTokens.title(context)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
