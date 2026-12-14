import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../data/models/feedback_item.dart';

/// "similar Feedback" under the New Feedback fields: existing feedback with
/// a similar meaning, so the user can open one, heart it or comment instead
/// of posting the same again. A quiet grey line says a slow search is
/// running (under the heading, with the last cards dimmed until the new
/// ones arrive) or, without cards, that the last one found nothing;
/// otherwise nothing shows. The line is a live region, so screen readers
/// announce it without moving focus (WCAG 4.1.3:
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

  /// The last cards while a new search runs, as the feedback list dims its
  /// old page while another loads.
  static const searchingOpacity = 0.5;
  static const _dimDuration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      if (!searching && !none) return const SizedBox.shrink();
      return Padding(padding: const EdgeInsets.only(top: topGap), child: _line(context));
    }
    return Padding(
      padding: const EdgeInsets.only(top: topGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(sentenceCase(CommunityLocalizations.of(context).similarFeedback), style: RefreshTokens.title(context)),
          const SizedBox(height: headingGap),
          if (searching) ...[_line(context), const SizedBox(height: headingGap)],
          // The last cards stay, dimmed and not tappable, until the new
          // search answers: they may be about to go.
          AnimatedOpacity(
            opacity: searching ? searchingOpacity : 1,
            duration: _dimDuration,
            child: IgnorePointer(
              ignoring: searching,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
            ),
          ),
        ],
      ),
    );
  }

  /// "Looking for similar feedback…" or "No similar feedback found".
  Widget _line(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    // Text only, no spinner: background content loads without one
    // (ux-standards.md), and the line is enough of a hint.
    return Semantics(
      liveRegion: true,
      child: Text(searching ? l.similarSearching : l.noSimilarFeedback, style: RefreshTokens.meta(context)),
    );
  }
}

/// "↓ 3 similar feedback" over Cancel and Submit. The list sits under all
/// the fields, so while typing it is often below the keyboard; this says
/// it is there and scrolls to it. Hidden while the list's heading is in
/// view.
class SimilarFeedbackJump extends StatefulWidget {
  const SimilarFeedbackJump({super.key, required this.count, required this.list});

  final int count;

  /// The [SimilarFeedbackList]'s key.
  final GlobalKey list;

  /// The list's heading counts as seen once this much of it shows.
  static const _seenHeight = 48.0;
  static const scrollDuration = Duration(milliseconds: 300);

  @override
  State<SimilarFeedbackJump> createState() => _SimilarFeedbackJumpState();
}

class _SimilarFeedbackJumpState extends State<SimilarFeedbackJump> {
  ScrollPosition? _position;
  bool _listInView = true;

  @override
  Widget build(BuildContext context) {
    // The keyboard opening or closing changes what is in view.
    MediaQuery.viewInsetsOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    if (_listInView) return const SizedBox.shrink();
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: RefreshColors.tonal(context),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RefreshTokens.controlRadius)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _jump,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: RefreshTokens.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_downward, size: 20, color: scheme.onSurface),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l.similarFound(widget.count),
                    style: RefreshTokens.body(context, color: scheme.onSurface, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted) return;
    final listContext = widget.list.currentContext;
    final list = listContext?.findRenderObject();
    if (listContext == null || list is! RenderBox || !list.attached) return;
    final scrollable = Scrollable.maybeOf(listContext);
    final position = scrollable?.position;
    if (position != _position) {
      _position?.removeListener(_check);
      _position = position?..addListener(_check);
    }
    final viewport = scrollable?.context.findRenderObject();
    if (viewport is! RenderBox) return;
    final headingTop = list.localToGlobal(const Offset(0, SimilarFeedbackList.topGap)).dy;
    final viewportBottom = viewport.localToGlobal(Offset(0, viewport.size.height)).dy;
    final inView = headingTop + SimilarFeedbackJump._seenHeight <= viewportBottom;
    if (inView != _listInView) setState(() => _listInView = inView);
  }

  void _jump() {
    final listContext = widget.list.currentContext;
    if (listContext == null) return;
    Scrollable.ensureVisible(listContext, duration: SimilarFeedbackJump.scrollDuration, curve: Curves.easeInOut);
  }
}
