import 'package:flutter/material.dart';

import '../../data/models/feedback_item.dart';
import '../l10n/community_localizations.dart';
import '../navigation/community_screens.dart';
import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';
import '../utils/formatters.dart';
import 'emoji_text.dart';
import 'refresh_buttons.dart';
import 'translation_toggle.dart';
import 'unread_dot.dart';

/// Type emoji used on cards and in the topic picker.
String feedbackTypeEmoji(FeedbackType type) {
  switch (type) {
    case FeedbackType.improvement:
      return '🛠️';
    case FeedbackType.problem:
      return '⚠️';
    case FeedbackType.idea:
      return '💡';
  }
}

/// One feedback item in a list: type, number, age, text, status, cost,
/// comment count and hearts. A Problem shows its screen path, description,
/// steps and device details instead of the text; an Improvement its screen
/// path under the text, when it has one.
///
/// The texts show in the reader's language when the server translated
/// them. With [onToggleOriginal] (the detail card), a "Show original" link
/// under them switches to the text as written ([showOriginal]) and back.
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({
    super.key,
    required this.item,
    this.onTap,
    this.onReact,
    this.onEdit,
    this.showOriginal = false,
    this.onToggleOriginal,
    this.now,
  });

  /// Settings-17: the new-status dot sits 7.5 after the status.
  static const _statusDotGap = 7.5;

  /// Between the age and the unread dot at the card's top right. Figma's
  /// unread card has no age there (Settings-17), so the dot follows it.
  static const _unreadDotGap = 6.0;

  /// Between the status and the cost, and after the cost.
  static const _costGap = 12.0;

  /// Between the comment count and the heart.
  static const _heartGap = 8.0;

  final FeedbackItem item;

  /// Tapping the card outside the heart, for example to open its detail.
  final VoidCallback? onTap;

  /// Tapping the heart. Null shows the hearts read-only.
  final VoidCallback? onReact;

  /// Shows an edit button after the age (the admin on the detail card).
  final VoidCallback? onEdit;

  /// The texts as written, not in the reader's language.
  final bool showOriginal;

  /// Shows the "Show original" link when there is a translation.
  final VoidCallback? onToggleOriginal;

  /// For tests. Defaults to the current time.
  final DateTime? now;

  /// Card colour, radius 16, a faint edge, 16 inside. The top row is 48
  /// high, so the edit button gets its full tap area in the corner.
  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final card = RefreshColors.card(context);
    final shown = item.shown(original: showOriginal);
    final onToggleOriginal = this.onToggleOriginal;
    final hasToggle = onToggleOriginal != null && item.translation != null;
    final body = RefreshTokens.body(context);
    final meta = RefreshTokens.meta(context, on: card);
    final onEdit = this.onEdit;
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
          padding: const EdgeInsets.fromLTRB(RefreshTokens.cardPadding, 0, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: RefreshTokens.minTarget,
                child: Row(
                  children: [
                    EmojiText(feedbackTypeEmoji(item.type), size: 20),
                    const SizedBox(width: 8),
                    Text('#${item.number}', style: meta?.copyWith(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(formatAge(l, item.createdAt, now: now), style: meta),
                    if (item.unread) ...[
                      const SizedBox(width: _unreadDotGap),
                      UnreadDot(semanticsLabel: l.unreadUpdates),
                    ],
                    if (onEdit != null)
                      RefreshIconButton(
                        tooltip: l.editFeedback,
                        onPressed: onEdit,
                        color: RefreshColors.meta(context, on: card),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                      )
                    else
                      const SizedBox(width: RefreshTokens.cardPadding - 4),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: RefreshTokens.cardPadding - 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_hasProblemDetails(shown))
                      _ProblemDetails(item: shown, style: body)
                    else ...[
                      Text(shown.text, style: body),
                      // An Improvement's optional screen, as on a Problem.
                      if (shown.type == FeedbackType.improvement && shown.screenPath != null) ...[
                        const SizedBox(height: _ProblemDetails._descriptionGap),
                        _ScreenPath(path: shown.screenPath!, style: body),
                      ],
                    ],
                    if (hasToggle)
                      TranslationToggle(showingOriginal: showOriginal, onTap: onToggleOriginal)
                    else
                      const SizedBox(height: 4),
                    _bottomRow(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomRow(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final card = RefreshColors.card(context);
    final scheme = Theme.of(context).colorScheme;
    final costCents = item.costCents;
    final status = item.status;
    // Every part (status, cost, 💬 count, ❤️ pill) sits on one text
    // baseline; centring them one by one left the heart's number lower.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Status and cost together on the left (Johannes, 22 Nov); the
        // counts stay at the right edge. Both shrink with "…" when the row
        // is short, so the counts always fit.
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (status != null) Flexible(child: _Status(status: status)),
              if (item.unreadStatus && status != null) ...[
                const SizedBox(width: _statusDotGap),
                UnreadDot(semanticsLabel: l.newStatus),
              ],
              if (costCents != null) ...[
                if (status != null) const SizedBox(width: _costGap),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '💰', style: emojiStyle(RefreshTokens.countEmojiSize)),
                        TextSpan(text: ' ${formatAmount(l, costCents, item.currency)}'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RefreshTokens.meta(
                      context,
                      color: RefreshColors.readable(CommunityColors.of(context).cost, scheme.onSurface, card, 4.5),
                      weight: FontWeight.w600,
                    )?.copyWith(fontSize: RefreshTokens.countTextSize),
                  ),
                ),
              ],
              const SizedBox(width: _costGap),
            ],
          ),
        ),
        _Count(
          emoji: '💬',
          count: item.commentCount,
          semanticsLabel: item.unreadComments
              ? '${l.commentCount(item.commentCount)}, ${l.newComments}'
              : l.commentCount(item.commentCount),
          unread: item.unreadComments,
        ),
        const SizedBox(width: _heartGap),
        _ReactionButton(item: item, onTap: onReact),
      ],
    );
  }
}

/// Problems posted with the Problem form have steps. Anything else shows
/// its text.
bool _hasProblemDetails(FeedbackItem item) =>
    item.type == FeedbackType.problem && (item.steps?.isNotEmpty ?? false);

/// The description ("What went wrong?"), 📲 path, "1. … → 2. …" and the
/// device line.
///
/// The optional description comes first, in the main text colour and
/// Medium on a box in the field grey, so it stands out from the details
/// below it.
class _ProblemDetails extends StatelessWidget {
  const _ProblemDetails({required this.item, required this.style});

  final FeedbackItem item;
  final TextStyle? style;

  /// Settings-8: the steps start 31.5 below the path's line, the device
  /// line 29 below the steps' last line.
  static const _pathGap = 11.5;
  static const _deviceGap = 9.0;
  static const _descriptionPadding = 12.0;
  static const _descriptionGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final path = item.screenPath;
    final description = item.description;
    final steps = item.steps ?? const <String>[];
    final appVersion = item.appVersion;
    final device = [
      item.osVersion,
      if (appVersion != null) l.appVersionShort(appVersion),
      item.deviceModel,
    ].whereType<String>().join('  ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (description != null) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: RefreshColors.field(context),
              borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(_descriptionPadding),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  description,
                  style: style?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: _descriptionGap),
        ],
        if (path != null) ...[
          _ScreenPath(path: path, style: style),
          const SizedBox(height: _pathGap),
        ],
        Text.rich(
          TextSpan(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const TextSpan(text: ' → '),
                TextSpan(
                  text: '${i + 1}. ',
                  style: TextStyle(color: theme.colorScheme.primary),
                ),
                TextSpan(text: steps[i]),
              ],
            ],
          ),
          style: style,
        ),
        if (device.isNotEmpty) ...[
          const SizedBox(height: _deviceGap),
          Text(
            device,
            style: style?.copyWith(color: CommunityColors.deviceLine(context)),
          ),
        ],
      ],
    );
  }
}

/// "📲 Inventory → Sell Item": the screen a Problem happens on, or an
/// Improvement is about.
class _ScreenPath extends StatelessWidget {
  const _ScreenPath({required this.path, required this.style});

  /// As saved, for example `Inventory > Sell Item`.
  final String path;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    // Saved in English; shown in the app's language where the tree knows it.
    final screens = CommunityScreens.of(context);
    List<String> labels(List<String> names) => screenPathLabels(context, names, screens);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '📲', style: emojiStyle(16)),
          TextSpan(text: ' ${formatScreenPath(path, labels: labels)}'),
        ],
      ),
      style: style,
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.status});

  final FeedbackStatus status;

  @override
  Widget build(BuildContext context) {
    final label = feedbackStatusLabel(CommunityLocalizations.of(context), status);
    final color = CommunityColors.of(context).status(status);
    // On a narrow card with a long cost, many comments and the new-status
    // dot, not even 💪 fits: the status gives way instead of overflowing.
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < RefreshTokens.countEmojiSize + _gap
          ? const SizedBox.shrink()
          : _row(context, label, color),
    );
  }

  /// Between 💪 and the label.
  static const _gap = 6.0;

  Widget _row(BuildContext context, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const EmojiText('💪', size: RefreshTokens.countEmojiSize),
        const SizedBox(width: _gap),
        // Shrinks on narrow phones instead of pushing into the counts.
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: RefreshTokens.meta(
              context,
              color: RefreshColors.readable(
                color,
                Theme.of(context).colorScheme.onSurface,
                RefreshColors.card(context),
                4.5,
              ),
              weight: FontWeight.w600,
            )?.copyWith(fontSize: RefreshTokens.countTextSize),
          ),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.emoji, required this.count, required this.semanticsLabel, this.unread = false});

  /// Between the emoji and the number.
  static const _gap = 6.0;

  final String emoji;
  final int count;
  final String semanticsLabel;

  /// A dot on the emoji's top-right corner (Settings-17).
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          UnreadBadge(visible: unread, child: EmojiText(emoji, size: RefreshTokens.countEmojiSize)),
          const SizedBox(width: _gap),
          Text(
            '$count',
            style: RefreshTokens.meta(
              context,
              color: theme.colorScheme.onSurface,
              weight: FontWeight.w600,
            )?.copyWith(fontSize: RefreshTokens.countTextSize),
          ),
        ],
      ),
    );
  }
}

/// The heart count: a 40 high tonal pill with a 48 tap area; when the user
/// has hearted it, a border in the heart colour fades in.
class _ReactionButton extends StatelessWidget {
  const _ReactionButton({required this.item, required this.onTap});

  static const _borderAnimation = Duration(milliseconds: 150);
  static const _pillPadding = 14.0;
  static const _borderWidth = 1.5;

  final FeedbackItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final reacted = CommunityColors.of(context).reacted;
    // Transparent rather than none, so the border fades in and out.
    final border = item.reacted ? reacted : reacted.withValues(alpha: 0);
    final onTap = this.onTap;
    return Semantics(
      label: l.reactionCount(item.reactionCount),
      hint: onTap == null ? null : (item.reacted ? l.removeHeart : l.addHeart),
      button: onTap != null,
      toggled: onTap == null ? null : item.reacted,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: AnimatedContainer(
            duration: _borderAnimation,
            height: 40,
            decoration: ShapeDecoration(
              color: RefreshColors.tonal(context),
              shape: StadiumBorder(side: BorderSide(color: border, width: _borderWidth)),
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _pillPadding),
                  child: Center(
                    widthFactor: 1,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '❤️', style: emojiStyle(RefreshTokens.countEmojiSize)),
                          TextSpan(text: ' ${item.reactionCount}'),
                        ],
                      ),
                      style: RefreshTokens.meta(context, color: scheme.onSurface, weight: FontWeight.w600)
                          ?.copyWith(fontSize: RefreshTokens.countTextSize),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
