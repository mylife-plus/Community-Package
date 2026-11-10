import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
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

/// Sizes measured on Figma's "edit Feedback" sheet (Settings-11).
abstract final class EditFeedbackMetrics {
  static const titleGap = 28.0;
  static const typeBoxSize = Size(185, 47);
  static const typeBoxRadius = 4.0;

  /// "Type" at 7 from the left; its cap top 5 below the border, the
  /// value's baseline 8 above it (the text boxes start a little higher).
  static const typeBoxPadding = EdgeInsets.fromLTRB(7, 2.5, 7, 3);
  static const typeValueLeft = 10.0;
  static const typeLabelHeight = 17 / 14;
  static const typeValueHeight = 1.2;

  /// Not in Figma (0 there): iOS emoji reach higher than Figma's, and
  /// touched "Type" without it. Makes the box 49.5 instead of 47.
  static const typeLabelGap = 3.0;

  /// Between an emoji and its text, as on the feedback card. The emoji
  /// keeps its own width: iOS draws them wider than Figma's 💡.
  static const emojiGap = 4.0;
  static const typeToCard = 22.5;
  static const cardPadding = EdgeInsets.fromLTRB(12, 10.5, 12, 19.5);
  static const cardEmojiLeft = 2.0;
  static const cardHeaderGap = 12.0;
  static const cardToActions = 25.5;
}

/// "edit Feedback" (Settings-11): the type, then the text in the card, and
/// ✗, a red 🗑 and ✓. An Improvement and an Idea can switch to each other;
/// a Problem keeps its type and edits only "What went wrong?". The 🗑 shows
/// only with [canDelete] and asks first.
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
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      // Above the keyboard while typing.
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            CommunityTokens.screenPadding,
            28,
            CommunityTokens.screenPadding,
            CommunityTokens.actionsBottomGap,
          ),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _text,
            builder:
                (context, value, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.editFeedbackTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: EditFeedbackMetrics.titleGap),
                    Center(
                      child: Builder(
                        builder: (anchor) => _TypeBox(type: _type, onTap: _isProblem ? null : () => _pickType(anchor)),
                      ),
                    ),
                    const SizedBox(height: EditFeedbackMetrics.typeToCard),
                    _TextCard(
                      type: _type,
                      number: widget.item.number,
                      controller: _text,
                      hint: _isProblem ? l.problemDescriptionHint : l.topicHint,
                      maxLength: widget.maxLength,
                    ),
                    const SizedBox(height: EditFeedbackMetrics.cardToActions),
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

/// The Type box: "Type" small at the top, the emoji and the type below.
/// Opens the Improvement/Idea menu; a Problem's box does nothing.
class _TypeBox extends StatelessWidget {
  const _TypeBox({required this.type, required this.onTap});

  final FeedbackType type;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    // Fixed line heights, so the two lines fill Figma's 47 pt box whatever
    // line height the host's text theme has.
    final label = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 14,
      height: EditFeedbackMetrics.typeLabelHeight,
      fontWeight: FontWeight.w400,
      color: CommunityColors.muted(context),
    );
    final value = CommunityTextField.textStyle(context)?.copyWith(height: EditFeedbackMetrics.typeValueHeight);
    final radius = BorderRadius.circular(EditFeedbackMetrics.typeBoxRadius);
    return Semantics(
      button: onTap != null,
      label: l.typeFieldLabel,
      value: feedbackTypeLabel(l, type),
      excludeSemantics: true,
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          // Figma's #525252 on black: white at 32%.
          side: BorderSide(color: theme.colorScheme.onSurface.withValues(alpha: 0.32)),
          borderRadius: radius,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Grows with large text instead of clipping it.
            constraints: BoxConstraints(
              minWidth: EditFeedbackMetrics.typeBoxSize.width,
              maxWidth: EditFeedbackMetrics.typeBoxSize.width * textScaler.scale(1).clamp(1.0, 1.6),
              minHeight: EditFeedbackMetrics.typeBoxSize.height,
            ),
            // The label at the top and the value at the bottom, as in Figma,
            // however tall the box gets.
            child: IntrinsicHeight(
              child: Padding(
                padding: EditFeedbackMetrics.typeBoxPadding,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.typeFieldLabel, style: label, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: EditFeedbackMetrics.typeLabelGap),
                    Padding(
                      padding: EdgeInsets.only(
                        left: EditFeedbackMetrics.typeValueLeft - EditFeedbackMetrics.typeBoxPadding.left,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            feedbackTypeEmoji(type),
                            style: emojiStyle(20).copyWith(height: EditFeedbackMetrics.typeValueHeight),
                          ),
                          const SizedBox(width: EditFeedbackMetrics.emojiGap),
                          Flexible(
                            child: Text(
                              feedbackTypeLabel(l, type),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: value,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    // No borders or fill of the host app's input theme: the card is the box.
    const none = InputBorder.none;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: CommunityColors.border(context)),
        borderRadius: BorderRadius.circular(CommunityTokens.cardRadius),
      ),
      child: Padding(
        padding: EditFeedbackMetrics.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: EditFeedbackMetrics.cardEmojiLeft),
                EmojiText(feedbackTypeEmoji(type), size: 20),
                const SizedBox(width: EditFeedbackMetrics.emojiGap),
                Text(
                  '#$number',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w200,
                    color: onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: EditFeedbackMetrics.cardHeaderGap),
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
                hintStyle: CommunityTextField.hintStyle(context),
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
