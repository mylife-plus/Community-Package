import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/models/my_comment.dart';

/// One of the user's own comments in My History, in the feedback card's
/// look: 💬, the feedback's number and the age on a 48 high top line, the
/// comment, then the feedback it is on (its type and first two lines).
/// Tapping it opens the feedback with the comment in view.
class MyCommentCard extends StatelessWidget {
  const MyCommentCard({super.key, required this.comment, this.onTap, this.now});

  final MyComment comment;
  final VoidCallback? onTap;

  /// For tests. Defaults to the current time.
  final DateTime? now;

  /// Between the comment and the feedback it is on.
  static const _feedbackGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final card = RefreshColors.card(context);
    final meta = RefreshTokens.meta(context, on: card);
    final feedback = comment.feedback.shown();
    return Material(
      color: card,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: RefreshColors.faintBorder(context)),
        borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            RefreshTokens.cardPadding,
            0,
            RefreshTokens.cardPadding,
            RefreshTokens.cardPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: RefreshTokens.minTarget,
                child: Row(
                  children: [
                    const EmojiText('💬', size: 20),
                    const SizedBox(width: 8),
                    Text('#${feedback.number}', style: meta?.copyWith(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(formatAge(l, comment.createdAt, now: now), style: meta),
                  ],
                ),
              ),
              Text(comment.text, style: RefreshTokens.body(context)),
              const SizedBox(height: _feedbackGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EmojiText(feedbackTypeEmoji(feedback.type), size: RefreshTokens.countEmojiSize),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feedback.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: meta,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
