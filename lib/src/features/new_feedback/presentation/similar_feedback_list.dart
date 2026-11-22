import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../data/models/feedback_item.dart';

/// "similar Feedback" under the New Feedback fields: existing feedback with
/// a similar meaning, so the user can open one, heart it or comment instead
/// of posting the same again. Nothing shows while [items] is empty.
class SimilarFeedbackList extends StatelessWidget {
  const SimilarFeedbackList({super.key, required this.items, required this.onOpen, required this.onReact});

  final List<FeedbackItem> items;
  final ValueChanged<FeedbackItem> onOpen;
  final ValueChanged<FeedbackItem> onReact;

  // From the Figma export (frames Settings-2 and Settings-4): the heading's
  // text sits about 34 px under the rules link's tap area and 12 px above
  // the first card.
  static const topGap = 34.0;
  static const headingGap = 12.0;

  /// The refreshed look: on the 8 pt grid, the heading at the title size.
  static const refreshedTopGap = 24.0;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    if (CommunityRefresh.of(context)) return _refreshed(context);
    return Padding(
      padding: const EdgeInsets.only(top: topGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            CommunityLocalizations.of(context).similarFeedback,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w300,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: headingGap),
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const SizedBox(height: CommunityTokens.cardGap),
            FeedbackCard(
              key: ValueKey(item.number),
              item: item,
              onTap: () => onOpen(item),
              onReact: () => onReact(item),
            ),
          ],
        ],
      ),
    );
  }

  Widget _refreshed(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: refreshedTopGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(sentenceCase(CommunityLocalizations.of(context).similarFeedback), style: RefreshTokens.title(context)),
          const SizedBox(height: headingGap),
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const SizedBox(height: RefreshTokens.cardGap),
            FeedbackCard(
              key: ValueKey(item.number),
              item: item,
              onTap: () => onOpen(item),
              onReact: () => onReact(item),
            ),
          ],
        ],
      ),
    );
  }
}
