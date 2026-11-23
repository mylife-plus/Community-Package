import 'package:flutter/material.dart';

import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';
import 'emoji_text.dart';
import 'refresh_buttons.dart';

/// Link rows in one card (radius 16, a faint edge), split by faint
/// dividers that start under the label.
class CommunityLinkGroup extends StatelessWidget {
  const CommunityLinkGroup({super.key, required this.rows});

  final List<CommunityLinkRow> rows;

  static const rowHeight = 56.0;
  static const _emojiSize = 22.0;
  static const _emojiGap = 12.0;
  static const _dividerIndent = RefreshTokens.cardPadding + _emojiSize + _emojiGap;

  @override
  Widget build(BuildContext context) {
    final border = RefreshColors.faintBorder(context);
    return Material(
      color: RefreshColors.card(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, indent: _dividerIndent, color: border),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// One tappable row: emoji, label and an arrow.
class CommunityLinkRow extends StatelessWidget {
  const CommunityLinkRow({
    super.key,
    required this.emoji,
    required this.label,
    required this.onTap,
    this.count = 0,
    this.countLabel,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;

  /// A blue count before the arrow, such as feedback with news (Hashtag
  /// Groups: "2" in #2C9DFF, Medium 16). Hidden at 0.
  final int count;

  /// Read out for [count].
  final String? countLabel;

  /// On the group's card, 56 high, emoji 22, the label at 15 Medium, a
  /// rounded chevron in the secondary text colour.
  @override
  Widget build(BuildContext context) {
    final card = RefreshColors.card(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: CommunityLinkGroup.rowHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: RefreshTokens.cardPadding, vertical: 8),
          child: Row(
            children: [
              EmojiText(emoji, size: CommunityLinkGroup._emojiSize),
              const SizedBox(width: CommunityLinkGroup._emojiGap),
              Expanded(
                child: Text(
                  sentenceCase(label),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: RefreshTokens.body(context, weight: FontWeight.w500),
                ),
              ),
              if (count > 0) ...[
                Semantics(
                  label: countLabel,
                  excludeSemantics: countLabel != null,
                  child: Text(
                    '$count',
                    style: RefreshTokens.body(
                      context,
                      weight: FontWeight.w600,
                      color: RefreshColors.readable(
                        CommunityColors.of(context).unreadCount,
                        Theme.of(context).colorScheme.onSurface,
                        card,
                        4.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(Icons.chevron_right_rounded, size: 24, color: RefreshColors.meta(context, on: card)),
            ],
          ),
        ),
      ),
    );
  }
}
