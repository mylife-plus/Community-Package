import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../data/models/feedback_comment.dart';
import '../../../data/models/moderation_notice.dart';
import '../../admin/presentation/moderation_dialog.dart';

/// What the user chose in [EditCommentSheet]. Closing it any other way
/// gives null.
sealed class EditCommentResult {
  const EditCommentResult();
}

/// Save the comment with [text], trimmed and changed.
class SaveCommentEdit extends EditCommentResult {
  const SaveCommentEdit(this.text);

  final String text;
}

/// Delete the comment; the user already confirmed. When the admin deletes
/// someone else's comment, [moderation] holds the broken rule, the note and
/// the block for its author.
class DeleteCommentEdit extends EditCommentResult {
  const DeleteCommentEdit({this.moderation});

  final ModerationChoice? moderation;
}

/// "Edit comment" (Settings-12, refreshed look): the comment's text in a
/// filled field, then Cancel and Save, and Delete on its own row below,
/// away from Save. Delete asks first, saying whether replies stay. With
/// [moderate] (the admin, on someone else's comment) it asks for the broken
/// rule, a note and a block for the author instead (Violation popup).
class EditCommentSheet extends StatefulWidget {
  const EditCommentSheet({super.key, required this.comment, required this.maxLength, this.moderate = false});

  final FeedbackComment comment;
  final int maxLength;
  final bool moderate;

  @override
  State<EditCommentSheet> createState() => _EditCommentSheetState();
}

class _EditCommentSheetState extends State<EditCommentSheet> {
  late final _controller = TextEditingController(text: widget.comment.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (widget.moderate) {
      final choice = await showModerationDialog(context);
      if (choice != null && mounted) closePopup(context, DeleteCommentEdit(moderation: choice));
      return;
    }
    final l = CommunityLocalizations.of(context);
    final confirmed = await showCommunityConfirm(
      context,
      title: widget.comment.replies.isEmpty ? l.deleteCommentTitle : l.deleteCommentKeepsReplies,
      confirmLabel: l.delete,
      cancelLabel: l.keep,
    );
    if (confirmed && mounted) closePopup(context, const DeleteCommentEdit());
  }

  void _save() {
    final text = _controller.text.trim();
    // Saving the same text is the same as closing.
    closePopup(context, text == widget.comment.text ? null : SaveCommentEdit(text));
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      // Above the keyboard while typing.
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          // The drag handle above already leaves room at the top.
          padding: const EdgeInsets.fromLTRB(
            RefreshTokens.sheetPadding,
            0,
            RefreshTokens.sheetPadding,
            RefreshTokens.sheetPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.editCommentTitle, textAlign: TextAlign.center, style: RefreshTokens.title(context)),
              const SizedBox(height: RefreshTokens.sheetPadding),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CommunityTextField(
                      controller: _controller,
                      hint: l.newCommentHint,
                      maxLength: widget.maxLength,
                    ),
                    const SizedBox(height: RefreshTokens.sheetPadding),
                    CommunityFormActions(
                      cancelLabel: l.cancel,
                      submitLabel: l.save,
                      deleteLabel: l.delete,
                      onCancel: () => closePopup(context),
                      onDelete: _delete,
                      onSubmit: value.text.trim().isEmpty ? null : _save,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
