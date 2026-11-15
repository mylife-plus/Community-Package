import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_icons.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/inner_shadow.dart';
import '../../../core/widgets/translation_toggle.dart';
import '../../../data/models/feedback_comment.dart';
import 'comment_field.dart';

/// A top-level comment with its replies, in one box (Settings-6): age and
/// text, then a "💬 2" chip that opens and closes the replies, and at the
/// end of the open thread a grey "+" that turns into a focused reply field
/// ([replying]). Left empty, the field turns back into the "+" (Johannes,
/// 11 Nov). The user's own comments have a ✏️
/// that opens Edit Comment; for the admin, every comment has one. Comments
/// by the admin carry an "Admin" label (Settings-8). A comment shown in
/// the reader's language has a "Show original" link under its text.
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

  /// For tests. Defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final divider = Divider(
      height: 1,
      thickness: 1,
      indent: CommunityTokens.commentDividerIndent,
      endIndent: CommunityTokens.commentDividerEndIndent,
      color: CommunityColors.commentDivider(context),
    );
    final l = CommunityLocalizations.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: CommunityColors.border(context)),
        borderRadius: BorderRadius.circular(CommunityTokens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: CommunityTokens.commentPadding.copyWith(bottom: 0),
            child: _CommentBody(
              comment: thread,
              onEdit: onEdit,
              canEdit: canEditAll,
              now: now,
              topLevel: true,
              showOriginal: showsOriginal(thread),
              onToggleOriginal: onToggleOriginal,
            ),
          ),
          // Settings-6: the chip sits 2 further out than the text and 6 under
          // it. The space around it takes taps too, so the chip is easier to
          // hit than its 26 px height.
          Align(
            alignment: Alignment.centerLeft,
            child: _RepliesChip(
              count: thread.replies.length,
              open: open,
              onTap: onToggle,
              tapPadding: EdgeInsets.only(
                left: CommunityTokens.repliesChipInset,
                top: CommunityTokens.commentGap,
                right: CommunityTokens.repliesChipInset,
                bottom: open ? CommunityTokens.repliesChipToDivider : CommunityTokens.commentPadding.bottom,
              ),
            ),
          ),
          if (open) ...[
            for (final reply in thread.replies) ...[
              divider,
              Padding(
                padding: CommunityTokens.commentPadding,
                child: _CommentBody(
                  comment: reply,
                  onEdit: onEdit,
                  canEdit: canEditAll,
                  now: now,
                  topLevel: false,
                  showOriginal: showsOriginal(reply),
                  onToggleOriginal: onToggleOriginal,
                ),
              ),
            ],
            divider,
            if (replying)
              Padding(
                padding: CommunityTokens.commentPadding,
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
            else
              SizedBox(
                height: CommunityTokens.replyAddRowHeight,
                child: Center(
                  child: IconButton(
                    tooltip: l.reply,
                    onPressed: onReply,
                    icon: SvgPicture.asset(
                      CommunityIcons.add,
                      package: CommunityIcons.package,
                      width: CommunityTokens.toolbarIconSize,
                      height: CommunityTokens.toolbarIconSize,
                      colorFilter: ColorFilter.mode(CommunityColors.commentAdd(context), BlendMode.srcIn),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Age (with "· edited"), the "Admin" label, the ✏️ for the user's own
/// comment (any comment for the admin), and the text, or "Comment deleted"
/// in its place.
class _CommentBody extends StatelessWidget {
  const _CommentBody({
    required this.comment,
    required this.onEdit,
    required this.canEdit,
    required this.now,
    required this.topLevel,
    required this.showOriginal,
    required this.onToggleOriginal,
  });

  final FeedbackComment comment;
  final ValueChanged<FeedbackComment> onEdit;

  /// The admin may edit it, though it isn't theirs.
  final bool canEdit;
  final DateTime? now;

  /// Top-level text is a step bolder than replies, as in Settings-6.
  final bool topLevel;

  /// The text as written, not in the reader's language.
  final bool showOriginal;
  final ValueChanged<FeedbackComment>? onToggleOriginal;

  /// The ✏️'s place in the row, as in Figma, and its tap area: 8 wider,
  /// reaching over the end of what is left of it (the age or "Admin").
  static const _editButtonSize = Size(40, 32);
  static const _editTapWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = CommunityColors.muted(context);
    final age = formatAge(l, comment.createdAt, now: now);
    final translated = comment.translatedText;
    final onToggleOriginal = this.onToggleOriginal;
    final hasToggle = !comment.deleted && translated != null && onToggleOriginal != null;
    final editable = comment.isMine || (canEdit && !comment.deleted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _editButtonSize.height,
          child: Stack(
            // The row fills the 32 px, as it did on its own.
            fit: StackFit.expand,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      comment.edited ? '$age · ${l.edited}' : age,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        color: muted,
                      ),
                    ),
                  ),
                  if (comment.isAdmin && !comment.deleted)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        l.adminLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: CommunityColors.of(context).admin,
                        ),
                      ),
                    ),
                  if (editable) SizedBox(width: _editButtonSize.width),
                ],
              ),
              if (editable)
                Positioned(
                  top: 0,
                  right: 0,
                  width: _editTapWidth,
                  height: _editButtonSize.height,
                  child: IconButton(
                    tooltip: l.editComment,
                    onPressed: () => onEdit(comment),
                    // The ✏️ stays centred on its Figma place.
                    padding: EdgeInsets.only(left: _editTapWidth - _editButtonSize.width),
                    constraints: BoxConstraints.tight(Size(_editTapWidth, _editButtonSize.height)),
                    icon: const EmojiText('✏️', size: 16),
                  ),
                ),
            ],
          ),
        ),
        if (comment.deleted)
          Text(
            l.commentDeleted,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w300,
              fontStyle: FontStyle.italic,
              color: muted,
            ),
          )
        else
          Text(
            showOriginal || translated == null ? comment.text : translated,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 16,
              fontWeight: topLevel ? FontWeight.w500 : FontWeight.w300,
              color: theme.colorScheme.onSurface,
            ),
          ),
        if (hasToggle) TranslationToggle(showingOriginal: showOriginal, onTap: () => onToggleOriginal(comment)),
      ],
    );
  }
}

/// "💬 2 ▼": opens the replies (▼) or closes them (▲). Without replies it
/// shows only 💬 and opens the reply field. Like the heart chip, it has
/// Figma's inner shadow and no border.
class _RepliesChip extends StatelessWidget {
  const _RepliesChip({required this.count, required this.open, required this.onTap, required this.tapPadding});

  final int count;
  final bool open;
  final VoidCallback onTap;

  /// Space around the chip that takes taps as well.
  final EdgeInsets tapPadding;

  /// Settings-6: a ▼ about 12 × 8.5 in Figma's icon grey.
  static const _arrowSize = Size(12, 8.5);

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final label = open ? l.hideReplies : (count == 0 ? l.reply : l.showReplies(count));
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      excludeSemantics: true,
      // A tap on the chip goes to its InkWell (the ripple); a tap in the
      // space around it to the GestureDetector.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: tapPadding,
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(CommunityTokens.cardRadius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: InnerShadow(
                radius: CommunityTokens.cardRadius,
                child: Container(
                  constraints: BoxConstraints(
                    minWidth: CommunityTokens.repliesChipSize.width,
                    minHeight: CommunityTokens.repliesChipSize.height,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const EmojiText('💬', size: 16),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '$count',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w300,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      CustomPaint(
                        size: _arrowSize,
                        painter: _ArrowPainter(up: open, color: CommunityColors.icon(context)),
                      ),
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

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.up, required this.color});

  final bool up;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = up
        ? (Path()
            ..moveTo(0, size.height)
            ..lineTo(size.width / 2, 0)
            ..lineTo(size.width, size.height))
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(size.width / 2, size.height)
            ..lineTo(size.width, 0));
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.up != up || old.color != color;
}
