import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../core/widgets/translation_toggle.dart';
import '../../../data/models/feedback_comment.dart';
import 'comment_field.dart';

/// A top-level comment with its replies, in one card (Settings-6 layout,
/// refreshed look): age and text, then a tonal "2 replies" chip that opens
/// and closes the replies with an animation, and at the end of the open
/// thread a "Reply" button that turns into a focused reply field
/// ([replying]). Left empty, the field turns back into the button
/// (Johannes, 11 Nov). The user's own comments have an edit button that
/// opens Edit Comment; for the admin, every comment has one. Comments by
/// the admin carry an "Admin" label (Settings-8). A comment shown in the
/// reader's language has a "Show original" link under its text.
class CommentThread extends StatelessWidget {
  const CommentThread({
    super.key,
    required this.thread,
    required this.open,
    required this.onToggle,
    required this.onEdit,
    required this.replyController,
    required this.replying,
    required this.onReply,
    required this.onLeaveReply,
    required this.sendingReply,
    required this.onSendReply,
    required this.maxLength,
    this.canEditAll = false,
    this.showsOriginal = _translated,
    this.onToggleOriginal,
    this.highlightId,
    this.highlightKey,
    this.now,
  });

  static bool _translated(FeedbackComment _) => false;

  final FeedbackComment thread;

  /// The replies and the reply field show.
  final bool open;
  final VoidCallback onToggle;

  /// The ✏️ of one of the user's own comments: [thread] or a reply.
  final ValueChanged<FeedbackComment> onEdit;
  final TextEditingController replyController;

  /// The reply field shows instead of the "+".
  final bool replying;

  /// The "+": show the reply field.
  final VoidCallback onReply;

  /// The reply field lost focus; the screen turns it back into the "+" if
  /// it is empty.
  final VoidCallback onLeaveReply;
  final bool sendingReply;
  final VoidCallback onSendReply;
  final int maxLength;

  /// The admin: a ✏️ on every comment that isn't deleted.
  final bool canEditAll;

  /// Whether a comment or reply is on show as written.
  final bool Function(FeedbackComment) showsOriginal;

  /// Switches a comment or reply between its translation and the original.
  /// Null shows no link.
  final ValueChanged<FeedbackComment>? onToggleOriginal;

  /// The comment or reply opened from My History: a primary bar at its
  /// left edge, and [highlightKey] on it, so the screen can scroll to it.
  final int? highlightId;
  final GlobalKey? highlightKey;

  /// The highlight bar's width.
  static const highlightWidth = 3.0;

  /// For tests. Defaults to the current time.
  final DateTime? now;

  Widget _body(BuildContext context, FeedbackComment comment) {
    final body = _CommentBody(
      comment: comment,
      onEdit: onEdit,
      canEdit: canEditAll,
      now: now,
      showOriginal: showsOriginal(comment),
      onToggleOriginal: onToggleOriginal,
    );
    if (comment.id != highlightId) return body;
    return DecoratedBox(
      key: highlightKey,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: Theme.of(context).colorScheme.primary, width: highlightWidth),
        ),
      ),
      child: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final card = RefreshColors.card(context);
    final divider = Divider(
      height: 1,
      thickness: 1,
      indent: RefreshTokens.cardPadding,
      endIndent: RefreshTokens.cardPadding,
      color: RefreshColors.faintBorder(context),
    );

    return Material(
      color: card,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: RefreshColors.faintBorder(context)),
        borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _body(context, thread),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _RepliesChip(count: thread.replies.length, open: open, onTap: onToggle),
            ),
          ),
          AnimatedSize(
            duration: RefreshTokens.expandDuration,
            curve: RefreshTokens.expandCurve,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final reply in thread.replies) ...[
                        divider,
                        _body(context, reply),
                      ],
                      divider,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        child: replying
                            ? Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Focus(
                                  canRequestFocus: false,
                                  skipTraversal: true,
                                  onFocusChange: (focused) {
                                    if (!focused) onLeaveReply();
                                  },
                                  child: CommentField(
                                    controller: replyController,
                                    sending: sendingReply,
                                    onSend: onSendReply,
                                    maxLength: maxLength,
                                    autofocus: true,
                                  ),
                                ),
                              )
                            : Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: onReply,
                                  style: TextButton.styleFrom(
                                    foregroundColor: Theme.of(context).colorScheme.primary,
                                    minimumSize: const Size(64, RefreshTokens.minTarget),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
                                    ),
                                    textStyle: RefreshTokens.body(context, weight: FontWeight.w600),
                                  ),
                                  icon: const Icon(Icons.subdirectory_arrow_right_rounded, size: 20),
                                  label: Text(l.reply),
                                ),
                              ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Age (with "· edited"), the "Admin" label, the edit button for the
/// user's own comment (any comment for the admin), and the text, or
/// "Comment deleted" in its place.
class _CommentBody extends StatelessWidget {
  const _CommentBody({
    required this.comment,
    required this.onEdit,
    required this.canEdit,
    required this.now,
    required this.showOriginal,
    required this.onToggleOriginal,
  });

  final FeedbackComment comment;
  final ValueChanged<FeedbackComment> onEdit;

  /// The admin may edit it, though it isn't theirs.
  final bool canEdit;
  final DateTime? now;

  /// The text as written, not in the reader's language.
  final bool showOriginal;
  final ValueChanged<FeedbackComment>? onToggleOriginal;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final card = RefreshColors.card(context);
    final age = formatAge(l, comment.createdAt, now: now);
    final translated = comment.translatedText;
    final onToggleOriginal = this.onToggleOriginal;
    final hasToggle = !comment.deleted && translated != null && onToggleOriginal != null;
    final editable = comment.isMine || (canEdit && !comment.deleted);

    // The meta row is 48 high, so the edit button gets its full tap area
    // in the card's corner; the text keeps the card's 16 inset.
    return Padding(
      padding: const EdgeInsets.fromLTRB(RefreshTokens.cardPadding, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: RefreshTokens.minTarget,
            child: Row(
              children: [
                // One Expanded for the age and the label, so the edit
                // button always ends at the card's edge. (A Flexible next to
                // a Spacer splits the free space between them, and the
                // button stopped half way.)
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          comment.edited ? '$age · ${l.edited}' : age,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RefreshTokens.meta(context, on: card),
                        ),
                      ),
                      if (comment.isAdmin && !comment.deleted) ...[
                        const SizedBox(width: 8),
                        _AdminLabel(label: l.adminLabel),
                      ],
                    ],
                  ),
                ),
                if (editable)
                  RefreshIconButton(
                    tooltip: l.editComment,
                    onPressed: () => onEdit(comment),
                    color: RefreshColors.meta(context, on: card),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: RefreshTokens.cardPadding - 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (comment.deleted)
                  Text(
                    l.commentDeleted,
                    style: RefreshTokens.body(
                      context,
                      color: RefreshColors.meta(context, on: card),
                    )?.copyWith(fontStyle: FontStyle.italic),
                  )
                else
                  Text(
                    showOriginal || translated == null ? comment.text : translated,
                    style: RefreshTokens.body(context, color: scheme.onSurface),
                  ),
                if (hasToggle)
                  TranslationToggle(showingOriginal: showOriginal, onTap: () => onToggleOriginal(comment)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Admin" in a small rounded tag, in the admin colour at 4.5:1 or more.
class _AdminLabel extends StatelessWidget {
  const _AdminLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final admin = CommunityColors.of(context).admin;
    final background = Color.alphaBlend(admin.withValues(alpha: 0.14), RefreshColors.card(context));
    final color = RefreshColors.readable(admin, scheme.onSurface, background, 4.5);
    return DecoratedBox(
      decoration: ShapeDecoration(color: background, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(label, style: RefreshTokens.meta(context, color: color, weight: FontWeight.w600)),
      ),
    );
  }
}

/// A tonal pill: "2 replies" with a chevron that turns as the replies open
/// and close. Without replies it reads "Reply" and opens the reply field.
/// The pill is 40 high; the 4 above and below take taps too (48).
class _RepliesChip extends StatelessWidget {
  const _RepliesChip({required this.count, required this.open, required this.onTap});

  final int count;
  final bool open;
  final VoidCallback onTap;

  static const _height = 40.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final background = RefreshColors.tonal(context);
    final semantics = open ? l.hideReplies : (count == 0 ? l.reply : l.showReplies(count));
    return Semantics(
      button: true,
      expanded: open,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: (RefreshTokens.minTarget - _height) / 2),
          child: Material(
            color: background,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: _height,
                child: Padding(
                  padding: EdgeInsets.only(left: 14, right: count == 0 ? 14 : 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        count == 0 ? l.reply : l.replyCount(count),
                        style: RefreshTokens.meta(context, color: scheme.onSurface, weight: FontWeight.w600),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 2),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: RefreshTokens.expandDuration,
                          curve: RefreshTokens.expandCurve,
                          child: Icon(Icons.expand_more_rounded, size: 20, color: scheme.onSurface),
                        ),
                      ],
                    ],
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
