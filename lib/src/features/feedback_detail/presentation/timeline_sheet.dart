import 'package:flutter/material.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/state/loading_state.dart';
import '../../../core/theme/community_tokens.dart';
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
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        // Settings-14: rows 368 wide (x11), 43 high, 1 apart.
        padding: const EdgeInsets.fromLTRB(_rowInset, 24, _rowInset, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const EmojiText('↪️', size: 24),
                const SizedBox(width: 8),
                Text(
                  l.timeline,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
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

/// Rows stacked into one rounded block, 1 px apart, like the Community
/// App links.
class _Rows extends StatelessWidget {
  const _Rows({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(CommunityTokens.rowRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: CommunityTokens.rowGap),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, this.now});

  final TimelineEvent event;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = CommunityColors.of(context);
    final (emoji, label, color) = switch (event.kind!) {
      TimelineKind.created => ('✍️', l.timelineCreated, theme.colorScheme.onSurface),
      TimelineKind.edited => ('✍️', l.timelineEdited, theme.colorScheme.onSurface),
      TimelineKind.planned => ('💪', feedbackStatusLabel(l, FeedbackStatus.planned), colors.statusPlanned),
      TimelineKind.inProgress => ('💪', feedbackStatusLabel(l, FeedbackStatus.inProgress), colors.statusInProgress),
      TimelineKind.done => ('💪', feedbackStatusLabel(l, FeedbackStatus.done), colors.statusDone),
    };
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _rowHeight),
        child: Padding(
          padding: CommunityTokens.rowPadding,
          child: Row(
            children: [
              EmojiText(emoji, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w500, color: color),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatAge(l, event.at, now: now),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                  color: CommunityColors.muted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bar = theme.colorScheme.onSurface.withValues(alpha: 0.12);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: SizedBox(
        height: CommunityTokens.rowHeight,
        child: Padding(
          padding: CommunityTokens.rowPadding,
          child: Row(
            children: [
              Container(width: 140, height: 14, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(4))),
              const Spacer(),
              Container(width: 48, height: 14, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(4))),
            ],
          ),
        ),
      ),
    );
  }
}

const _rowInset = 11.0;
const _rowHeight = 43.0;
