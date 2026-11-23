import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../data/models/feedback_item.dart';

/// What the user chose in [EditFeedbackSheet]. Closing it any other way
/// gives null.
sealed class EditFeedbackResult {
  const EditFeedbackResult();
}

/// Save the changed values: [type] and [text] for an Improvement or an
/// Idea, [description] for a Problem (blank removes it). Null leaves one
/// as it is.
class SaveFeedbackEdit extends EditFeedbackResult {
  const SaveFeedbackEdit({this.type, this.text, this.description});

  final FeedbackType? type;
  final String? text;
  final String? description;
}

/// Delete the feedback; the user already confirmed.
class DeleteFeedbackFromEdit extends EditFeedbackResult {
  const DeleteFeedbackFromEdit();
}

/// Sizes of the "edit Feedback" sheet (Settings-11's layout, on the
/// refreshed 8 pt grid).
abstract final class EditFeedbackMetrics {
  /// Figma's type box width; at least 56 high for its two lines.
  static const refreshedTypeBoxSize = Size(185, 56);
  static const refreshedTypeBoxPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
  static const refreshedTypeToCard = 16.0;
}

/// "edit Feedback" (Settings-11, refreshed look): the type, then the text
/// in the card, then Cancel and Save, with Delete on its own row. An
/// Improvement and an Idea can switch to each other; a Problem keeps its
/// type and edits only "What went wrong?". Delete shows only with
/// [canDelete] and asks first.
class EditFeedbackSheet extends StatefulWidget {
  const EditFeedbackSheet({super.key, required this.item, required this.maxLength, required this.canDelete});

  final FeedbackItem item;
  final int maxLength;
  final bool canDelete;

  @override
  State<EditFeedbackSheet> createState() => _EditFeedbackSheetState();
}

class _EditFeedbackSheetState extends State<EditFeedbackSheet> {
  late FeedbackType _type = widget.item.type;
  late final _text = TextEditingController(text: _isProblem ? widget.item.description ?? '' : widget.item.text);

  bool get _isProblem => widget.item.type == FeedbackType.problem;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickType(BuildContext anchor) async {
    final l = CommunityLocalizations.of(context);
    final picked = await showCommunityDropdown<FeedbackType>(
      anchor,
      builder:
          (menuContext) => CommunityMenuFrame(
            children: [
              for (final type in const [FeedbackType.improvement, FeedbackType.idea])
                CommunityMenuRow(
                  emoji: feedbackTypeEmoji(type),
                  label: Text(feedbackTypeLabel(l, type)),
                  selected: _type == type,
                  onTap: () => closePopup(menuContext, type),
                ),
            ],
          ),
    );
    if (picked != null && mounted) setState(() => _type = picked);
  }

  Future<void> _delete() async {
    final l = CommunityLocalizations.of(context);
    final confirmed = await showCommunityConfirm(
      context,
      title: l.deleteFeedbackTitle,
      confirmLabel: l.delete,
      cancelLabel: l.keep,
    );
    if (confirmed && mounted) closePopup(context, const DeleteFeedbackFromEdit());
  }

  void _save() {
    final item = widget.item;
    final text = _text.text.trim();
    if (_isProblem) {
      // Saving the same text is the same as closing.
      closePopup(context, text == (item.description ?? '') ? null : SaveFeedbackEdit(description: text));
      return;
    }
    final typeChanged = _type != item.type;
    final textChanged = text != item.text;
    closePopup(
      context,
      typeChanged || textChanged
          ? SaveFeedbackEdit(type: typeChanged ? _type : null, text: textChanged ? text : null)
          : null,
    );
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
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _text,
            builder:
                (context, value, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      sentenceCase(l.editFeedbackTitle),
                      textAlign: TextAlign.center,
                      style: RefreshTokens.title(context),
                    ),
                    const SizedBox(height: RefreshTokens.sheetPadding),
                    Center(
                      child: Builder(
                        builder: (anchor) => _TypeBox(type: _type, onTap: _isProblem ? null : () => _pickType(anchor)),
                      ),
                    ),
                    const SizedBox(height: EditFeedbackMetrics.refreshedTypeToCard),
                    _TextCard(
                      type: _type,
                      number: widget.item.number,
                      controller: _text,
                      hint: _isProblem ? l.problemDescriptionHint : l.topicHint,
                      maxLength: widget.maxLength,
                    ),
                    const SizedBox(height: RefreshTokens.sheetPadding),
                    CommunityFormActions(
                      cancelLabel: l.cancel,
                      submitLabel: l.save,
                      deleteLabel: l.delete,
                      onCancel: () => closePopup(context),
                      onDelete: widget.canDelete ? _delete : null,
                      // A Problem may lose its description; the others need text.
                      onSubmit: !_isProblem && value.text.trim().isEmpty ? null : _save,
                    ),
                  ],
                ),
          ),
        ),
      ),
    );
  }
}

/// The Type box (refreshed look): filled, radius 12, "Type" small at the
/// top, the emoji and the type below. Opens the Improvement/Idea menu with
/// a ripple; a Problem's box does nothing.
class _TypeBox extends StatelessWidget {
  const _TypeBox({required this.type, required this.onTap});

  final FeedbackType type;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final fill = RefreshColors.field(context);
    final radius = BorderRadius.circular(RefreshTokens.controlRadius);
    const size = EditFeedbackMetrics.refreshedTypeBoxSize;
    return Semantics(
      button: onTap != null,
      label: l.typeFieldLabel,
      value: feedbackTypeLabel(l, type),
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Grows with large text instead of clipping it.
            constraints: BoxConstraints(
              minWidth: size.width,
              maxWidth: size.width * textScaler.scale(1).clamp(1.0, 1.6),
              minHeight: size.height,
            ),
            child: Padding(
              padding: EditFeedbackMetrics.refreshedTypeBoxPadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.typeFieldLabel,
                    style: RefreshTokens.meta(context, on: fill),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmojiText(feedbackTypeEmoji(type), size: 18),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          feedbackTypeLabel(l, type),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RefreshTokens.body(context, weight: FontWeight.w500)?.copyWith(height: 1.25),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The card with the type, the number and the editable text.
class _TextCard extends StatelessWidget {
  const _TextCard({
    required this.type,
    required this.number,
    required this.controller,
    required this.hint,
    required this.maxLength,
  });

  final FeedbackType type;
  final int number;
  final TextEditingController controller;
  final String hint;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final card = RefreshColors.card(context);
    // No borders or fill of the host app's input theme: the card is the box.
    const none = InputBorder.none;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card,
        border: Border.all(color: RefreshColors.faintBorder(context)),
        borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RefreshTokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EmojiText(feedbackTypeEmoji(type), size: 20),
                const SizedBox(width: 8),
                Text('#$number', style: RefreshTokens.meta(context, on: card)?.copyWith(fontSize: RefreshTokens.bodySize)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLength: maxLength,
              minLines: 1,
              maxLines: CommunityTextField.maxLines,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: CommunityTextField.textStyle(context),
              buildCounter: CommunityTextField.counter,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: RefreshTokens.body(context, color: RefreshColors.meta(context, on: card)),
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: none,
                enabledBorder: none,
                focusedBorder: none,
                disabledBorder: none,
                errorBorder: none,
                focusedErrorBorder: none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
