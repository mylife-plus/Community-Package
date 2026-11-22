import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../data/models/feedback_comment.dart';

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

/// Delete the comment; the user already confirmed.
class DeleteCommentEdit extends EditCommentResult {
  const DeleteCommentEdit();
}

/// Block the author and delete the comment (admin); the Violation popup
/// asks for the rule and the days next.
class BlockCommentAuthorEdit extends EditCommentResult {
  const BlockCommentAuthorEdit();
}

/// "Edit comment" (Settings-12, refreshed look): the comment's text in a
/// filled field, then Cancel and Save, and Delete on its own row below,
/// away from Save. Delete asks first, saying whether replies stay. With
/// [canBlock] (the admin, on someone else's comment) Block user sits next
/// to Delete.
class EditCommentSheet extends StatefulWidget {
  const EditCommentSheet({super.key, required this.comment, required this.maxLength, this.canBlock = false});

  final FeedbackComment comment;
  final int maxLength;
  final bool canBlock;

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
    // Refreshed look even when opened without showCommunitySheet's flag.
    return CommunityRefresh(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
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
                      blockLabel: l.blockUser,
                      onBlock: widget.canBlock ? () => closePopup(context, const BlockCommentAuthorEdit()) : null,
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
