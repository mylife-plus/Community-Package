import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_icons.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../data/models/costs_tips.dart';
import '../../admin/presentation/admin_edit_feedback_sheet.dart' show maxCostCents, parseCostCents;
import 'costs_tips_controller.dart';

/// Longest cost description; the backend checks the same.
const maxCostDescription = 100;

/// Longest manual tip title; the backend checks the same.
const maxTipTitle = 25;

/// Longest category name; the backend checks the same.
const maxCategoryName = 25;

/// The emoji the admin picks from for tips and categories: a fixed set, no
/// emoji keyboard.
const pickableEmoji = [
  '☕️', '🍕', '🍺', '🍰', '🎁', '💝', //
  '❤️', '🙏', '👏', '🎉', '⭐️', '🚀', //
  '💡', '🛠️', '🔧', '🔄', '🐛', '🖥️', //
  '☁️', '📱', '💻', '🔒', '📈', '📣', //
  '🎨', '📚', '🧾', '💳', '🏦', '🧧', //
];

/// "add Cost" (Settings-20): Date, Category, Description and Cost, then ✗
/// and ✓. [onSave] runs behind a loading dialog; the sheet closes when it
/// succeeds and shows its error otherwise.
class AddCostSheet extends StatefulWidget {
  const AddCostSheet({
    super.key,
    required this.loadCategories,
    required this.addCategory,
    required this.onSave,
    this.today,
  });

  final Future<List<CostCategory>> Function() loadCategories;
  final Future<CostCategory> Function({required String emoji, required String name}) addCategory;
  final Future<AppError?> Function(NewCost cost) onSave;

  /// For tests.
  final DateTime? today;

  // Settings-20, measured on the 2x export (px/2).
  static const titleTop = 24.0;
  static const titleGap = 18.0;
  static const dateGap = 19.0;
  static const categoryGap = 10.0;
  static const descriptionGap = 13.5;
  static const actionsGap = 63.0;
  static const categoryWidth = 185.0;
  static const amountWidth = 183.0;

  @override
  State<AddCostSheet> createState() => _AddCostSheetState();
}

class _AddCostSheetState extends State<AddCostSheet> {
  late DateTime _day = _dateOnly(widget.today ?? DateTime.now());
  final _description = TextEditingController();
  final _amount = TextEditingController();
  List<CostCategory>? _categories;
  CostCategory? _category;
  AppError? _categoriesError;
  AppError? _saveError;
  bool _showErrors = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _categoriesError = null);
    try {
      final categories = await widget.loadCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _category ??= categories.isEmpty ? null : categories.first;
      });
    } on AppError catch (e) {
      if (mounted) setState(() => _categoriesError = e);
    }
  }

  bool get _descriptionValid => _description.text.trim().isNotEmpty;

  int? get _cents => _amountCents(_amount.text);

  Future<void> _pickCategory(BuildContext anchor) async {
    final categories = _categories;
    if (categories == null) {
      await _loadCategories();
      return;
    }
    final l = CommunityLocalizations.of(context);
    final picked = await showCommunityDropdown<_CategoryChoice>(
      anchor,
      builder:
          (menuContext) => CommunityMenuFrame(
            children: [
              for (final category in categories)
                CommunityMenuRow(
                  emoji: category.emoji,
                  label: Text(category.name),
                  selected: category.id == _category?.id,
                  onTap: () => closePopup(menuContext, _CategoryChoice(category)),
                ),
              CommunityMenuRow(
                emoji: '➕',
                label: Text(l.newCategory),
                selected: false,
                onTap: () => closePopup(menuContext, const _CategoryChoice(null)),
              ),
            ],
          ),
    );
    if (picked == null || !mounted) return;
    final category = picked.category ?? await _newCategory();
    if (category != null && mounted) setState(() => _category = category);
  }

  /// The new Category popup, then saving it. Null when cancelled.
  Future<CostCategory?> _newCategory() async {
    final entered = await showCommunityDialog<({String emoji, String name})>(
      context,
      builder: (dialogContext) => const NewCategoryDialog(),
    );
    if (entered == null || !mounted) return null;
    try {
      final category = await runWithLoading(
        context,
        () => widget.addCategory(emoji: entered.emoji, name: entered.name),
      );
      if (mounted) {
        setState(() {
          final categories = _categories ?? const [];
          if (!categories.any((c) => c.id == category.id)) _categories = [...categories, category];
        });
      }
      return category;
    } on AppError catch (e) {
      if (mounted) setState(() => _saveError = e);
      return null;
    }
  }

  Future<void> _save() async {
    final cents = _cents;
    final category = _category;
    if (!_descriptionValid || cents == null || category == null) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() => _saveError = null);
    final cost = NewCost(day: _day, categoryId: category.id, description: _description.text.trim(), amountCents: cents);
    final error = await runWithLoading(context, () => widget.onSave(cost));
    if (!mounted) return;
    if (error == null) {
      closePopup(context);
    } else {
      setState(() => _saveError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final colors = CommunityColors.of(context);
    final category = _category;
    final categoriesError = _categoriesError;
    final saveError = _saveError;
    return _SheetFrame(
      title: l.addCost,
      titleTop: AddCostSheet.titleTop,
      listenable: Listenable.merge([_description, _amount]),
      children: [
        const SizedBox(height: AddCostSheet.titleGap),
        Center(child: DateBox(day: _day, today: widget.today, onChanged: (day) => setState(() => _day = day))),
        const SizedBox(height: AddCostSheet.dateGap),
        // Figma's 185 at least; a longer name widens the box up to the form's
        // width before it is cut off.
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: AddCostSheet.categoryWidth),
            child: IntrinsicWidth(
              child: Builder(
                builder:
                    (anchor) => _PickerField(
                      label: l.category,
                      emoji: category?.emoji,
                      value: category?.name,
                      loading: _categories == null && categoriesError == null,
                      errorText: categoriesError == null ? null : errorMessage(l, categoriesError),
                      onTap: () => _pickCategory(anchor),
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AddCostSheet.categoryGap),
        // Its own context, inside the frame's SheetFields.
        Builder(
          builder: (context) => TextField(
            controller: _description,
            minLines: 3,
            maxLines: 4,
            maxLength: maxCostDescription,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: CommunityTextField.textStyle(context),
            buildCounter: CommunityTextField.counter,
            decoration: CommunityTextField.decoration(
              context,
              hint: l.description,
              errorText: _showErrors && !_descriptionValid ? l.enterDescription : null,
            ).copyWith(hintStyle: _regularHint(context), alignLabelWithHint: true),
          ),
        ),
        const SizedBox(height: AddCostSheet.descriptionGap),
        // Settings-20: the Cost box starts where Figma's 185 px Category box
        // starts, also when a long name widens the Category box.
        Center(
          child: SizedBox(
            width: AddCostSheet.categoryWidth,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: AddCostSheet.amountWidth,
                child: AmountField(
                  controller: _amount,
                  label: l.cost,
                  color: colors.cost,
                  errorText: _showErrors && _cents == null ? l.invalidCost : null,
                ),
              ),
            ),
          ),
        ),
        if (saveError != null) _SaveError(error: saveError),
        const SizedBox(height: AddCostSheet.actionsGap),
        CommunityFormActions(
          cancelLabel: l.cancel,
          submitLabel: l.save,
          onCancel: () => closePopup(context),
          onSubmit: _save,
        ),
      ],
    );
  }
}

class _CategoryChoice {
  const _CategoryChoice(this.category);

  /// Null is "new Category".
  final CostCategory? category;
}

/// "add Tip" (Settings-22): Date, an emoji box and the Title, and the Tip
/// amount, then ✗ and ✓. [onSave] runs like [AddCostSheet.onSave].
class AddTipSheet extends StatefulWidget {
  const AddTipSheet({super.key, required this.onSave, this.today});

  final Future<AppError?> Function(NewTip tip) onSave;

  /// For tests.
  final DateTime? today;

  // Settings-22, measured on the 2x export (px/2).
  static const titleTop = 27.0;
  static const titleGap = 26.0;
  static const dateGap = 18.0;
  static const titleRowGap = 15.0;
  static const actionsGap = 66.0;
  static const titleWidth = 232.0;
  static const amountWidth = 183.0;

  @override
  State<AddTipSheet> createState() => _AddTipSheetState();
}

class _AddTipSheetState extends State<AddTipSheet> {
  late DateTime _day = _dateOnly(widget.today ?? DateTime.now());
  final _title = TextEditingController();
  final _amount = TextEditingController();
  String? _emoji;
  AppError? _saveError;
  bool _showErrors = false;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  bool get _titleValid => _title.text.trim().isNotEmpty;

  int? get _cents => _amountCents(_amount.text);

  Future<void> _save() async {
    final cents = _cents;
    final emoji = _emoji;
    if (!_titleValid || cents == null || emoji == null) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() => _saveError = null);
    final tip = NewTip(day: _day, emoji: emoji, title: _title.text.trim(), amountCents: cents);
    final error = await runWithLoading(context, () => widget.onSave(tip));
    if (!mounted) return;
    if (error == null) {
      closePopup(context);
    } else {
      setState(() => _saveError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final saveError = _saveError;
    final emojiMissing = _showErrors && _emoji == null;
    final titleMissing = _showErrors && !_titleValid;
    return _SheetFrame(
      title: l.addTip,
      titleTop: AddTipSheet.titleTop,
      listenable: Listenable.merge([_title, _amount]),
      children: [
        const SizedBox(height: AddTipSheet.titleGap),
        Center(child: DateBox(day: _day, today: widget.today, onChanged: (day) => setState(() => _day = day))),
        const SizedBox(height: AddTipSheet.dateGap),
        Center(
          child: SizedBox(
            width: EmojiBox.size.width + EmojiBox.gap + AddTipSheet.titleWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EmojiBox(
                  emoji: _emoji,
                  label: l.chooseEmoji,
                  error: emojiMissing,
                  onPicked: (emoji) => setState(() => _emoji = emoji),
                ),
                const SizedBox(width: EmojiBox.gap),
                Expanded(
                  child: CommunityTextField(
                    controller: _title,
                    hint: l.tipTitle,
                    maxLength: maxTipTitle,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    errorText: emojiMissing ? l.chooseEmoji : (titleMissing ? l.enterTitle : null),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AddTipSheet.titleRowGap),
        // Settings-22: the Tip box starts where the Title box starts.
        Center(
          child: SizedBox(
            width: EmojiBox.size.width + EmojiBox.gap + AddTipSheet.titleWidth,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: EmojiBox.size.width + EmojiBox.gap),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: AddTipSheet.amountWidth,
                  child: AmountField(
                    controller: _amount,
                    label: l.tipAmount,
                    color: CommunityColors.of(context).tip,
                    errorText: _showErrors && _cents == null ? l.invalidCost : null,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (saveError != null) _SaveError(error: saveError),
        const SizedBox(height: AddTipSheet.actionsGap),
        CommunityFormActions(
          cancelLabel: l.cancel,
          submitLabel: l.save,
          onCancel: () => closePopup(context),
          onSubmit: _save,
        ),
      ],
    );
  }
}

/// "new Category": an emoji box and a name, then ✗ and ✓. Closes with the
/// emoji and the trimmed name, or null.
class NewCategoryDialog extends StatefulWidget {
  const NewCategoryDialog({super.key});

  @override
  State<NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<NewCategoryDialog> {
  final _name = TextEditingController();
  String? _emoji;
  bool _showErrors = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final emoji = _emoji;
    final name = _name.text.trim();
    if (emoji == null || name.isEmpty) {
      setState(() => _showErrors = true);
      return;
    }
    closePopup(context, (emoji: emoji, name: name));
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final emojiMissing = _showErrors && _emoji == null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 24, 12, CommunityTokens.actionsBottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.newCategory,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EmojiBox(
                emoji: _emoji,
                label: l.chooseEmoji,
                error: emojiMissing,
                onPicked: (emoji) => setState(() => _emoji = emoji),
              ),
              const SizedBox(width: EmojiBox.gap),
              Expanded(
                child: ListenableBuilder(
                  listenable: _name,
                  builder:
                      (context, _) => CommunityTextField(
                        controller: _name,
                        hint: l.categoryName,
                        maxLength: maxCategoryName,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _save(),
                        errorText:
                            emojiMissing
                                ? l.chooseEmoji
                                : (_showErrors && _name.text.trim().isEmpty ? l.enterName : null),
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          CommunityFormActions(
            cancelLabel: l.cancel,
            submitLabel: l.save,
            onCancel: () => closePopup(context),
            onSubmit: _save,
          ),
        ],
      ),
    );
  }
}

/// The Date box (Settings-20, -22): 112×41, caption "Date" 12 and the day
/// 20 Regular in the language's short date. Tapping it opens the date
/// picker, from 2000 to today.
class DateBox extends StatelessWidget {
  const DateBox({super.key, required this.day, required this.onChanged, this.today});

  final DateTime day;
  final ValueChanged<DateTime> onChanged;

  /// For tests.
  final DateTime? today;

  static const size = Size(112, 41);
  static const _padding = EdgeInsets.fromLTRB(6, 3, 6, 3);

  /// Figma's caption colour (#C1C1C1) in dark mode.
  static const _captionDark = Color(0xFFC1C1C1);

  Future<void> _pick(BuildContext context) async {
    final last = _dateOnly(today ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: day.isAfter(last) ? last : day,
      firstDate: DateTime(2000),
      lastDate: last,
    );
    if (picked != null) onChanged(_dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final formatted = MaterialLocalizations.of(context).formatCompactDate(day);
    final radius = BorderRadius.circular(CommunityTokens.fieldRadius);
    final caption = theme.brightness == Brightness.dark ? _captionDark : CommunityColors.muted(context);
    return Semantics(
      button: true,
      label: l.date,
      value: formatted,
      excludeSemantics: true,
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: CommunityColors.fieldBorder(context)),
        ),
        child: InkWell(
          onTap: () => _pick(context),
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: size.width, minHeight: size.height),
            child: Padding(
              padding: _padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                // Tighter than the package's 1.25: Figma's caption and date
                // don't fit its 41 px box at their full line heights.
                children: [
                  Text(
                    l.date,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                      color: caption,
                    ),
                  ),
                  Text(formatted, style: CommunityTextField.textStyle(context)?.copyWith(height: 1.1)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The square "+" box before the tip title (Settings-22, 49×48): opens the
/// emoji grid and then shows the emoji picked.
class EmojiBox extends StatelessWidget {
  const EmojiBox({super.key, required this.emoji, required this.label, required this.onPicked, this.error = false});

  final String? emoji;
  final String label;
  final ValueChanged<String> onPicked;

  /// Drawn with the error border.
  final bool error;

  static const size = Size(49, 48);

  /// Settings-22: 11 between the box and the title.
  static const gap = 11.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(CommunityTokens.fieldRadius);
    final emoji = this.emoji;
    return Semantics(
      button: true,
      label: label,
      value: emoji,
      excludeSemantics: true,
      child: Builder(
        builder:
            (anchor) => Material(
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: error ? theme.colorScheme.error : CommunityColors.fieldBorder(context)),
              ),
              child: InkWell(
                borderRadius: radius,
                onTap: () async {
                  final picked = await showEmojiGrid(anchor, selected: emoji);
                  if (picked != null) onPicked(picked);
                },
                child: SizedBox.fromSize(
                  size: size,
                  child: Center(
                    child:
                        emoji == null
                            ? SvgPicture.asset(
                              CommunityIcons.add,
                              package: CommunityIcons.package,
                              width: 24,
                              height: 24,
                              colorFilter: ColorFilter.mode(CommunityColors.muted(context), BlendMode.srcIn),
                            )
                            : EmojiText(emoji, size: 26),
                  ),
                ),
              ),
            ),
      ),
    );
  }
}

/// The fixed emoji grid under [anchor]: 6 by 5. Null when closed without
/// a pick.
Future<String?> showEmojiGrid(BuildContext anchor, {String? selected}) {
  return showCommunityDropdown<String>(
    anchor,
    builder: (menuContext) {
      final scheme = Theme.of(menuContext).colorScheme;
      return Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CommunityTokens.topicRadius),
          side: BorderSide(color: scheme.primary),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            width: _emojiCell * 6,
            child: Wrap(
              children: [
                for (final emoji in pickableEmoji)
                  Semantics(
                    selected: emoji == selected,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(CommunityTokens.rowRadius),
                      onTap: () => closePopup(menuContext, emoji),
                      child: Container(
                        width: _emojiCell,
                        height: _emojiCell,
                        alignment: Alignment.center,
                        decoration:
                            emoji == selected
                                ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(CommunityTokens.rowRadius),
                                  border: Border.all(color: scheme.primary),
                                )
                                : null,
                        child: EmojiText(emoji, size: 26),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// One cell of the emoji grid: a full tap target.
const _emojiCell = 44.0;

/// An amount in USD with 💰, in [color] (red costs, green tips).
class AmountField extends StatelessWidget {
  const AmountField({super.key, required this.controller, required this.label, required this.color, this.errorText});

  final TextEditingController controller;
  final String label;
  final Color color;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      textInputAction: TextInputAction.done,
      style: CommunityTextField.textStyle(context)?.copyWith(color: color),
      decoration: CommunityTextField.decoration(
        context,
        hint: label,
        label: label,
        leading: const EmojiText('💰', size: 20),
        suffixText: '\$',
        errorText: errorText,
      ).copyWith(suffixStyle: CommunityTextField.textStyle(context)?.copyWith(color: color)),
    );
  }
}

/// A box that looks like a sheet field and opens a menu, like the admin's
/// Progress box.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.emoji,
    required this.value,
    required this.loading,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String? emoji;
  final String? value;
  final bool loading;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final emoji = this.emoji;
    final value = this.value;
    return Semantics(
      button: true,
      label: label,
      value: value,
      excludeSemantics: true,
      child: Stack(
        children: [
          InputDecorator(
            decoration: CommunityTextField.decoration(
              context,
              hint: loading ? '…' : label,
              label: label,
              leading: emoji == null ? null : EmojiText(emoji, size: 20),
              errorText: errorText,
            ),
            isEmpty: value == null,
            child: Text(
              value ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CommunityTextField.textStyle(context),
            ),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(CommunityTokens.fieldRadius)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The error of a failed save, above the ✗ and ✓.
class _SaveError extends StatelessWidget {
  const _SaveError({required this.error});

  final AppError error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        errorMessage(CommunityLocalizations.of(context), error),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }
}

/// Title and fields of an add sheet, scrolling above the keyboard.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.titleTop, required this.listenable, required this.children});

  final String title;
  final double titleTop;
  final Listenable listenable;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SheetFields(
      child: Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            CommunityTokens.screenPadding,
            titleTop,
            CommunityTokens.screenPadding,
            CommunityTokens.actionsBottomGap,
          ),
          child: ListenableBuilder(
            listenable: listenable,
            builder:
                (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    ...children,
                  ],
                ),
          ),
        ),
      ),
      ),
    );
  }
}

/// The description's hint: 20 Regular in #9F9F9F (Settings-20), lighter
/// than the forms' placeholder.
TextStyle? _regularHint(BuildContext context) => CommunityTextField.hintStyle(
  context,
)?.copyWith(fontWeight: FontWeight.w400, color: CommunityColors.sheetPlaceholder(context));

/// Cents of a typed amount, or null when blank, zero or not an amount.
int? _amountCents(String text) {
  final parsed = parseCostCents(text);
  final cents = parsed.cents;
  return parsed.valid && cents != null && cents > 0 && cents <= maxCostCents ? cents : null;
}

DateTime _dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);
