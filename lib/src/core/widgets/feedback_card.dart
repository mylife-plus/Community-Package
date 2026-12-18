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
    this.showCounts = true,
    this.now,
  });

  /// Settings-17: the new-status dot sits 7.5 after the status.
  static const _statusDotGap = 7.5;

  /// Between the age and the unread dot at the card's top right. Figma's
  /// unread card has no age there (Settings-17), so the dot follows it.
  static const _unreadDotGap = 6.0;

  /// Between the status and the cost (Johannes, round 3: a bit more room;
  /// "in progress" and a cost still fit one line at 320 in all languages).
  static const _costGap = 12.0;

  /// At least this much between the cost (or status) and the counts.
  static const _countsGap = 8.0;

  /// Between the comment count and the heart (Johannes, round 3: a bit more
  /// room).
  static const _heartGap = 12.0;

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

  /// The status, cost, comments and hearts row. Off for a card that only
  /// shows what was posted (the notice of a deleted feedback).
  final bool showCounts;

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
                    // With the padding below, 16 under the text, as at the sides.
                    if (showCounts) _bottomRow(context) else const SizedBox(height: RefreshTokens.cardPadding - 12),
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
    final costCents = item.costCents;
    final status = item.status;
    final cost = costCents == null ? null : formatAmount(l, costCents, item.currency);
    final statusDot = item.unreadStatus && status != null;
    final counts = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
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
    return LayoutBuilder(
      builder: (context, box) {
        // Status and cost together on the left (Johannes, 22 Nov), the
        // counts at the right edge, all on one text baseline (centring them
        // one by one left the heart's number lower).
        // One pixel spare for rounding between the measure and the layout.
        if (_oneLineWidth(context, cost, statusDot) + 1 <= box.maxWidth) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    // Measured to fit, so only the cost may give way: two
                    // Flexibles would each get half and cut a long status.
                    if (status != null) _Status(status: status),
                    if (statusDot) ...[
                      const SizedBox(width: _statusDotGap),
                      UnreadDot(semanticsLabel: l.newStatus),
                    ],
                    if (cost != null) ...[
                      if (status != null) const SizedBox(width: _costGap),
                      Flexible(child: _Cost(amount: cost)),
                    ],
                    const SizedBox(width: _countsGap),
                  ],
                ),
              ),
              counts,
            ],
          );
        }
        // Too long for one line (a long cost, very large text): status and
        // cost get a line of their own and the counts go below them, so no
        // text is cut off.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Wrap(
              spacing: _costGap,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (status != null) _Status(status: status, wrap: true),
                if (statusDot) UnreadDot(semanticsLabel: l.newStatus),
                if (cost != null) _Cost(amount: cost, wrap: true),
              ],
            ),
            Align(alignment: AlignmentDirectional.centerEnd, child: counts),
          ],
        );
      },
    );
  }

  /// The bottom row's width on one line, measured with the styles its
  /// parts use.
  double _oneLineWidth(BuildContext context, String? cost, bool statusDot) {
    final status = item.status;
    var width = 0.0;
    if (status != null) {
      width += _Status.width(context, status);
      if (statusDot) width += _statusDotGap + UnreadDot.size;
    }
    if (cost != null) {
      if (status != null) width += _costGap;
      width += _textWidth(context, _Cost.span(context, cost));
    }
    return width +
        _countsGap +
        _textWidth(context, _Count.span(context, '💬', item.commentCount)) +
        _Count.gap +
        _heartGap +
        _ReactionButton.pillPadding * 2 +
        _textWidth(context, _ReactionButton.span(context, item.reactionCount));
  }
}

/// [span]'s width on one line, at the app's text size.
double _textWidth(BuildContext context, InlineSpan span) {
  final painter = TextPainter(
    text: span,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// The counts, the status and the cost on a card: small and semibold, in
/// [color] (the main text colour by default).
TextStyle? _countStyle(BuildContext context, {Color? color}) => RefreshTokens.meta(
  context,
  color: color ?? Theme.of(context).colorScheme.onSurface,
  weight: FontWeight.w600,
)?.copyWith(fontSize: RefreshTokens.countTextSize);

/// "💰 50 €" in the cost colour.
class _Cost extends StatelessWidget {
  const _Cost({required this.amount, this.wrap = false});

  /// Already formatted, with its currency.
  final String amount;

  /// May take more than one line instead of ending in "…".
  final bool wrap;

  static InlineSpan span(BuildContext context, String amount) {
    final color = RefreshColors.readable(
      CommunityColors.of(context).cost,
      Theme.of(context).colorScheme.onSurface,
      RefreshColors.card(context),
      4.5,
    );
    return TextSpan(
      style: _countStyle(context, color: color),
      children: [
        TextSpan(text: '💰', style: emojiStyle(RefreshTokens.countEmojiSize)),
        TextSpan(text: ' $amount'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Text.rich(
    span(context, amount),
    maxLines: wrap ? null : 1,
    overflow: wrap ? null : TextOverflow.ellipsis,
  );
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

/// "💪 in progress" in the status colour.
class _Status extends StatelessWidget {
  const _Status({required this.status, this.wrap = false});

  final FeedbackStatus status;

  /// May take more than one line instead of ending in "…".
  final bool wrap;

  /// Between 💪 and the label.
  static const _gap = 4.0;

  static TextStyle? _style(BuildContext context, FeedbackStatus status) => _countStyle(
    context,
    color: RefreshColors.readable(
      CommunityColors.of(context).status(status),
      Theme.of(context).colorScheme.onSurface,
      RefreshColors.card(context),
      4.5,
    ),
  );

  /// Its width on one line.
  static double width(BuildContext context, FeedbackStatus status) =>
      _textWidth(context, TextSpan(text: '💪', style: emojiStyle(RefreshTokens.countEmojiSize))) +
      _gap +
      _textWidth(
        context,
        TextSpan(text: feedbackStatusLabel(CommunityLocalizations.of(context), status), style: _style(context, status)),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const EmojiText('💪', size: RefreshTokens.countEmojiSize),
        const SizedBox(width: _gap),
        Flexible(
          child: Text(
            feedbackStatusLabel(CommunityLocalizations.of(context), status),
            maxLines: wrap ? null : 1,
            overflow: wrap ? null : TextOverflow.ellipsis,
            style: _style(context, status),
          ),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.emoji, required this.count, required this.semanticsLabel, this.unread = false});

  /// Between the emoji and the number.
  static const gap = 4.0;

  final String emoji;
  final int count;
  final String semanticsLabel;

  /// A dot on the emoji's top-right corner (Settings-17).
  final bool unread;

  /// The emoji and the number without the gap between them, for
  /// measuring.
  static InlineSpan span(BuildContext context, String emoji, int count) => TextSpan(
    style: _countStyle(context),
    children: [
      TextSpan(text: emoji, style: emojiStyle(RefreshTokens.countEmojiSize)),
      TextSpan(text: '$count'),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          UnreadBadge(visible: unread, child: EmojiText(emoji, size: RefreshTokens.countEmojiSize)),
          const SizedBox(width: gap),
          Text('$count', style: _countStyle(context)),
        ],
      ),
    );
  }
}

/// The heart count: a 32 high tonal pill with a 48 tap area; when the user
/// has hearted it, a border in the heart colour fades in.
class _ReactionButton extends StatelessWidget {
  const _ReactionButton({required this.item, required this.onTap});

  static const _borderAnimation = Duration(milliseconds: 150);
  static const pillPadding = 8.0;
  static const _pillHeight = 32.0;
  static const _borderWidth = 1.5;

  final FeedbackItem item;
  final VoidCallback? onTap;

  /// "❤️ 5".
  static InlineSpan span(BuildContext context, int count) => TextSpan(
    style: _countStyle(context),
    children: [
      TextSpan(text: '❤️', style: emojiStyle(RefreshTokens.countEmojiSize)),
      TextSpan(text: ' $count'),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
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
          // The pill is 32 high, its tap area 48.
          padding: const EdgeInsets.symmetric(vertical: (RefreshTokens.minTarget - _pillHeight) / 2),
          child: AnimatedContainer(
            duration: _borderAnimation,
            height: _pillHeight,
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
                  padding: const EdgeInsets.symmetric(horizontal: pillPadding),
                  child: Center(widthFactor: 1, child: Text.rich(span(context, item.reactionCount))),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
