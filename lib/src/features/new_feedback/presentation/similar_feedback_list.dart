import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../data/models/feedback_item.dart';

/// "similar Feedback" under the New Feedback fields: existing feedback with
/// a similar meaning, so the user can open one, heart it or comment instead
/// of posting the same again. Without cards, a quiet grey line says a slow
/// search is running or that the last one found nothing; otherwise nothing
/// shows. The line is a live region, so screen readers announce it without
/// moving focus (WCAG 4.1.3:
/// https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html).
class SimilarFeedbackList extends StatelessWidget {
  const SimilarFeedbackList({
    super.key,
    required this.items,
    this.searching = false,
    this.none = false,
    required this.onOpen,
    required this.onReact,
  });

  final List<FeedbackItem> items;

  /// A search is taking a while.
  final bool searching;

  /// The last search found nothing.
  final bool none;
  final ValueChanged<FeedbackItem> onOpen;
  final ValueChanged<FeedbackItem> onReact;

  /// On the 8 pt grid, the heading at the title size.
  static const topGap = 24.0;
  static const headingGap = 12.0;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return _status(context);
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

  Widget _status(BuildContext context) {
    if (!searching && !none) return const SizedBox.shrink();
    final l = CommunityLocalizations.of(context);
    // Text only, no spinner: background content loads without one
    // (ux-standards.md), and the line is enough of a hint.
    return Padding(
      padding: const EdgeInsets.only(top: topGap),
      child: Semantics(
        liveRegion: true,
        child: Text(searching ? l.similarSearching : l.noSimilarFeedback, style: RefreshTokens.meta(context)),
      ),
    );
  }
}
