import 'package:flutter/material.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/state/loading_state.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_message.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/models/timeline_event.dart';

/// The Timeline sheet (Settings-14): when the feedback was created,
/// edited, and each status it got, oldest first, with the age.
///
/// Loads with [load] when it opens; the loading and error states are its
/// own, so the detail screen behind it stays as it is.
class TimelineSheet extends StatefulWidget {
  const TimelineSheet({super.key, required this.load, this.now});

  final Future<List<TimelineEvent>> Function() load;

  /// For tests. Defaults to the current time.
  final DateTime? now;

  @override
  State<TimelineSheet> createState() => _TimelineSheetState();
}

class _TimelineSheetState extends State<TimelineSheet> {
  LoadingState _state = LoadingState.loading;
  List<TimelineEvent> _events = const [];
  AppError? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_state != LoadingState.loading) {
      setState(() {
        _state = LoadingState.loading;
        _error = null;
      });
    }
    try {
      final events = await widget.load();
      if (!mounted) return;
      setState(() {
        _events = events;
        _state = events.isEmpty ? LoadingState.empty : LoadingState.success;
      });
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _state = LoadingState.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Refreshed look even when opened without showCommunitySheet's flag.
    return CommunityRefresh(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        // The drag handle above already leaves room at the top.
        padding: const EdgeInsets.fromLTRB(
          RefreshTokens.sheetPadding,
          4,
          RefreshTokens.sheetPadding,
          RefreshTokens.sheetPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const EmojiText('↪️', size: 20),
                const SizedBox(width: 8),
                Flexible(child: Text(l.timeline, style: RefreshTokens.title(context))),
              ],
            ),
            const SizedBox(height: 16),
            ..._content(context, l),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, CommunityLocalizations l) {
    switch (_state) {
      case LoadingState.idle:
      case LoadingState.loading:
      case LoadingState.loadingMore:
        return [_Rows(children: List.filled(3, const _SkeletonRow()))];
      case LoadingState.error:
        return [
          CommunityMessage(emoji: '📡', title: errorMessage(l, _error!), actionLabel: l.retry, onAction: _load),
        ];
      case LoadingState.empty:
        return const [];
      case LoadingState.success:
        return [
          _Rows(children: [for (final event in _events) _EventRow(event: event, now: widget.now)]),
        ];
    }
  }
}

/// Rows in one card (the card colour, radius 16, a faint edge) with
/// faint dividers, like the screen picker.
class _Rows extends StatelessWidget {
  const _Rows({required this.children});

  final List<Widget> children;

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
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: border),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One event: ✍️ or 💪, the label (a status in its colour at 4.5:1),
/// the age in the secondary text colour. At least 48 high.
class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, this.now});

  final TimelineEvent event;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = CommunityColors.of(context);
    final card = RefreshColors.card(context);
    final (emoji, label, color) = switch (event.kind!) {
      TimelineKind.created => ('✍️', l.timelineCreated, scheme.onSurface),
      TimelineKind.edited => ('✍️', l.timelineEdited, scheme.onSurface),
      TimelineKind.planned => ('💪', feedbackStatusLabel(l, FeedbackStatus.planned), colors.statusPlanned),
      TimelineKind.inProgress => ('💪', feedbackStatusLabel(l, FeedbackStatus.inProgress), colors.statusInProgress),
      TimelineKind.done => ('💪', feedbackStatusLabel(l, FeedbackStatus.done), colors.statusDone),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _rowHeight),
      child: Padding(
        padding: _rowPadding,
        child: Row(
          children: [
            EmojiText(emoji, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: RefreshTokens.body(
                  context,
                  weight: FontWeight.w500,
                  color: RefreshColors.readable(color, scheme.onSurface, card, 4.5),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(formatAge(l, event.at, now: now), style: RefreshTokens.meta(context, on: card)),
          ],
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final bar = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12);
    Widget box(double width) =>
        Container(width: width, height: 14, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(4)));
    return SizedBox(
      height: _rowHeight,
      child: Padding(
        padding: _rowPadding,
        child: Row(children: [box(140), const Spacer(), box(48)]),
      ),
    );
  }
}

const _rowHeight = RefreshTokens.minTarget;
const _rowPadding = EdgeInsets.symmetric(horizontal: RefreshTokens.cardPadding, vertical: 8);
