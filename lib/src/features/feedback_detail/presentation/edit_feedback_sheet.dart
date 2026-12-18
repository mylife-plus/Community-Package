import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../../core/identity/device_details.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/navigation/community_screens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/models/moderation_notice.dart';
import '../../admin/presentation/moderation_dialog.dart';
import '../../new_feedback/domain/problem_steps.dart';
import '../../new_feedback/domain/screen_tree.dart';
import '../../new_feedback/presentation/new_feedback_controller.dart';
import '../../new_feedback/presentation/problem_fields.dart';
import '../../new_feedback/presentation/screen_picker_sheet.dart';

/// What the user chose in [EditFeedbackSheet]. Closing it any other way
/// gives null.
sealed class EditFeedbackResult {
  const EditFeedbackResult();
}

/// Save the changed values: [type] and [text] for an Improvement or an
/// Idea; [description] (never blank), [steps] and [screenPath] for a
/// Problem. Null leaves one as it is.
class SaveFeedbackEdit extends EditFeedbackResult {
  const SaveFeedbackEdit({this.type, this.text, this.description, this.steps, this.screenPath});

  final FeedbackType? type;
  final String? text;
  final String? description;
  final List<String>? steps;

  /// As saved, for example `Inventory > Sell Item`.
  final String? screenPath;
}

/// Delete the feedback; the user already confirmed. When the admin deletes
/// someone else's feedback, [moderation] holds the broken rule, the note
/// and the block for its author.
class DeleteFeedbackFromEdit extends EditFeedbackResult {
  const DeleteFeedbackFromEdit({this.moderation});

  final ModerationChoice? moderation;
}

/// Sizes of the "edit Feedback" sheet (Settings-11's layout, on the
/// refreshed 8 pt grid).
abstract final class EditFeedbackMetrics {
  /// Figma's type box width; at least 56 high for its two lines.
  static const refreshedTypeBoxSize = Size(185, 56);
  static const refreshedTypeBoxPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
  static const refreshedTypeToCard = 16.0;

  /// Between a Problem's fields, as in New Feedback.
  static const problemFieldGap = 12.0;
}

/// "edit Idea", "edit Problem", ... (Settings-11, refreshed look): the
/// type, then the text in the card, then Cancel and Save, with Delete on its
/// own row. An Improvement and an Idea can switch to each other; an
/// Improvement also has its optional screen. A Problem
/// keeps its type and edits the fields of New Feedback instead of the card:
/// "What went wrong?" (required), the screen and the steps; its device
/// details show read-only. Delete shows only with [canDelete] and asks
/// first; with [moderate] (the admin, on someone else's feedback) it asks
/// for the broken rule, a note and a block for the author (Violation
/// popup).
class EditFeedbackSheet extends StatefulWidget {
  const EditFeedbackSheet({
    super.key,
    required this.item,
    required this.maxLength,
    required this.canDelete,
    this.moderate = false,
  });

  final FeedbackItem item;
  final int maxLength;
  final bool canDelete;
  final bool moderate;

  @override
  State<EditFeedbackSheet> createState() => _EditFeedbackSheetState();
}

class _EditFeedbackSheetState extends State<EditFeedbackSheet> {
  late FeedbackType _type = widget.item.type;
  late final _text = TextEditingController(text: _isProblem ? widget.item.description ?? '' : widget.item.text);

  // A Problem's steps, and a Problem's or an Improvement's screen, as in
  // New Feedback.
  late final _steps = ProblemSteps(max: NewFeedbackController.maxSteps, initial: widget.item.steps ?? const []);
  List<ScreenChoice> _screens = const [];
  ScreenChoice? _screen;
  bool _screenRead = false;

  bool get _isProblem => widget.item.type == FeedbackType.problem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_screenRead) return;
    _screenRead = true;
    _screens = pickerScreens(CommunityScreens.of(context));
    final saved = widget.item.screenPath;
    if (saved != null) {
      // A screen renamed or removed since keeps its saved names.
      _screen = _screens.firstWhere(
        (choice) => choice.savedPath == saved,
        orElse: () => ScreenChoice(path: saved.split(screenPathSeparator)),
      );
    }
  }

  /// Like New Feedback's Submit: "What went wrong?", a step, and the
  /// screen when the app has a list of them.
  bool _canSaveProblem(String description) =>
      description.trim().isNotEmpty && _steps.filled.isNotEmpty && (_screens.isEmpty || _screen != null);

  Future<void> _pickScreen() async {
    FocusScope.of(context).unfocus();
    final choice = await showCommunitySheet<ScreenChoice>(
      context,
      id: ScreenPickerSheet,
      builder: (_) => ScreenPickerSheet(screens: _screens, selected: _screen),
    );
    if (choice != null && mounted) setState(() => _screen = choice);
  }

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
    if (widget.moderate) {
      final choice = await showModerationDialog(context);
      if (choice != null && mounted) closePopup(context, DeleteFeedbackFromEdit(moderation: choice));
      return;
    }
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
      final steps = _steps.filled;
      final stepsChanged = !listEquals(steps, item.steps ?? const <String>[]);
      final screenPath = _screen?.savedPath;
      final screenChanged = screenPath != null && screenPath != item.screenPath;
      final descriptionChanged = text != (item.description ?? '');
      // Saving the same values is the same as closing.
      closePopup(
        context,
        descriptionChanged || stepsChanged || screenChanged
            ? SaveFeedbackEdit(
                description: descriptionChanged ? text : null,
                steps: stepsChanged ? steps : null,
                screenPath: screenChanged ? screenPath : null,
              )
            : null,
      );
      return;
    }
    final typeChanged = _type != item.type;
    final textChanged = text != item.text;
    // An Improvement's screen; an Idea loses it on the server.
    final screenPath = _type == FeedbackType.improvement ? _screen?.savedPath : null;
    final screenChanged = screenPath != null && screenPath != item.screenPath;
    closePopup(
      context,
      typeChanged || textChanged || screenChanged
          ? SaveFeedbackEdit(
              type: typeChanged ? _type : null,
              text: textChanged ? text : null,
              screenPath: screenChanged ? screenPath : null,
            )
          : null,
    );
  }

  /// The Problem's fields, in New Feedback's order: "What went wrong?",
  /// the screen, the steps and the device details (read-only, as posted).
  List<Widget> _problemFields(BuildContext context, CommunityLocalizations l) {
    const gap = SizedBox(height: EditFeedbackMetrics.problemFieldGap);
    final steps = _steps.all;
    final item = widget.item;
    return [
      CommunityTextField(
        controller: _text,
        hint: l.problemDescriptionHint,
        maxLength: widget.maxLength,
        leading: const EmojiText('⚠️', size: 20),
      ),
      gap,
      if (_screens.isNotEmpty) ...[
        ScreenPickerField(screen: _screen, onTap: _pickScreen),
        gap,
      ],
      for (var i = 0; i < steps.length; i++) ...[
        if (i > 0) gap,
        ProblemStepField(
          key: ValueKey(steps[i].id),
          number: i + 1,
          initialText: steps[i].text,
          enabled: true,
          onChanged: (text) => setState(() => _steps.edit(steps[i].id, text)),
          onLeave: () {
            if (_steps.leave(steps[i].id)) setState(() {});
          },
        ),
      ],
      gap,
      DeviceDetailsRow(
        details: DeviceDetails(osVersion: item.osVersion, appVersion: item.appVersion, deviceModel: item.deviceModel),
      ),
    ];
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
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _text,
            builder:
                (context, value, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      editFeedbackTitle(l, _type),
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
                    if (_isProblem)
                      ..._problemFields(context, l)
                    else ...[
                      _TextCard(
                        type: _type,
                        number: widget.item.number,
                        controller: _text,
                        hint: l.topicHint,
                        maxLength: widget.maxLength,
                      ),
                      if (_type == FeedbackType.improvement && _screens.isNotEmpty) ...[
                        const SizedBox(height: EditFeedbackMetrics.problemFieldGap),
                        ScreenPickerField(screen: _screen, optional: true, onTap: _pickScreen),
                      ],
                    ],
                    const SizedBox(height: RefreshTokens.sheetPadding),
                    CommunityFormActions(
                      cancelLabel: l.cancel,
                      submitLabel: l.save,
                      deleteLabel: l.delete,
                      onCancel: () => closePopup(context),
                      onDelete: widget.canDelete ? _delete : null,
                      // Every type needs text: the Problem's "What went wrong?" too.
                      onSubmit: (_isProblem ? _canSaveProblem(value.text) : value.text.trim().isNotEmpty) ? _save : null,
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
