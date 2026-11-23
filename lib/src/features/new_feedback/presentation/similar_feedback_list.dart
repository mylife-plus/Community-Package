import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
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

  /// On the 8 pt grid, the heading at the title size.
  static const topGap = 24.0;
  static const headingGap = 12.0;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: topGap),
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
