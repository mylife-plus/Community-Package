import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../data/models/costs_tips.dart';
import '../../admin/presentation/admin_edit_feedback_sheet.dart' show costInputText, maxCostCents, parseCostCents;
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

/// "add Cost" (Settings-20, refreshed look): Date, Category, Description
/// and Cost, then Cancel and Save. [onSave] runs behind a loading dialog; the sheet closes when it
/// succeeds and shows its error otherwise.
///
/// With [initial] it is "edit Cost": the fields hold that cost, and
/// [onDelete] adds Delete, which asks first.
class AddCostSheet extends StatefulWidget {
  const AddCostSheet({
    super.key,
    required this.currency,
    required this.loadCategories,
    required this.addCategory,
    required this.onSave,
    this.initial,
    this.onDelete,
    this.today,
  });

  final Future<List<CostCategory>> Function() loadCategories;
  final Future<CostCategory> Function({required String emoji, required String name}) addCategory;
  final Future<AppError?> Function(NewCost cost) onSave;

  /// The cost being edited.
  final ManualCost? initial;
  final Future<AppError?> Function()? onDelete;

  /// The backend's currency, a lowercase ISO code; its symbol follows the amount.
  final String currency;

  /// For tests.
  final DateTime? today;

  // Settings-20's order and widths, on the refreshed 8 pt grid.
  static const titleGap = RefreshTokens.sheetPadding;
  static const dateGap = 16.0;
  static const categoryGap = RefreshTokens.cardGap;
  static const descriptionGap = RefreshTokens.cardGap;
  static const actionsGap = RefreshTokens.sheetPadding;
  static const categoryWidth = 185.0;
  static const amountWidth = 183.0;

  @override
  State<AddCostSheet> createState() => _AddCostSheetState();
}

class _AddCostSheetState extends State<AddCostSheet> {
  late DateTime _day = widget.initial?.day ?? _dateOnly(widget.today ?? DateTime.now());
  late final _description = TextEditingController(text: widget.initial?.description);
  final _amount = TextEditingController();
  List<CostCategory>? _categories;
  late CostCategory? _category = widget.initial?.category;
  AppError? _categoriesError;
  AppError? _saveError;
  bool _showErrors = false;
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The amount is written with the language's decimal mark, once.
    if (_filled) return;
    _filled = true;
    final initial = widget.initial;
    if (initial != null) _amount.text = costInputText(context, initial.amountCents);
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

  Future<void> _delete() async {
    final l = CommunityLocalizations.of(context);
    final error = await _confirmAndRun(context, l.deleteCostTitle, widget.onDelete!);
    if (error != null && mounted) setState(() => _saveError = error);
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final colors = CommunityColors.of(context);
    final category = _category;
    final categoriesError = _categoriesError;
    final saveError = _saveError;
    return _SheetFrame(
      title: widget.initial == null ? l.addCost : l.editCost,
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
            ).copyWith(alignLabelWithHint: true),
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
                  currency: widget.currency,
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
          deleteLabel: widget.onDelete == null ? null : l.delete,
          onCancel: () => closePopup(context),
          onDelete: widget.onDelete == null ? null : _delete,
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

/// "add Tip" (Settings-22, refreshed look): Date, an emoji box and the
/// Title, and the Tip amount, then Cancel and Save. [onSave] runs like [AddCostSheet.onSave].
///
/// With [initial], a manual tip, it is "edit Tip", with Delete like
/// [AddCostSheet].
class AddTipSheet extends StatefulWidget {
  const AddTipSheet({super.key, required this.currency, required this.onSave, this.initial, this.onDelete, this.today});

  final Future<AppError?> Function(NewTip tip) onSave;

  /// The manual tip being edited.
  final Tip? initial;
  final Future<AppError?> Function()? onDelete;

  /// The backend's currency, a lowercase ISO code; its symbol follows the amount.
  final String currency;

  /// For tests.
  final DateTime? today;

  // Settings-22's order and widths, on the refreshed 8 pt grid.
  static const titleGap = RefreshTokens.sheetPadding;
  static const dateGap = 16.0;
  static const titleRowGap = RefreshTokens.cardGap;
  static const actionsGap = RefreshTokens.sheetPadding;
  static const titleWidth = 232.0;
  static const amountWidth = 183.0;

  @override
  State<AddTipSheet> createState() => _AddTipSheetState();
}

class _AddTipSheetState extends State<AddTipSheet> {
  late DateTime _day = widget.initial?.localTime ?? _dateOnly(widget.today ?? DateTime.now());
  late final _title = TextEditingController(text: widget.initial?.title);
  final _amount = TextEditingController();
  late String? _emoji = widget.initial?.emoji;
  AppError? _saveError;
  bool _showErrors = false;
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final initial = widget.initial;
    if (initial != null) _amount.text = costInputText(context, initial.amountCents);
  }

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

  Future<void> _delete() async {
    final l = CommunityLocalizations.of(context);
    final error = await _confirmAndRun(context, l.deleteTipTitle, widget.onDelete!);
    if (error != null && mounted) setState(() => _saveError = error);
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final saveError = _saveError;
    final emojiMissing = _showErrors && _emoji == null;
    final titleMissing = _showErrors && !_titleValid;
    return _SheetFrame(
      title: widget.initial == null ? l.addTip : l.editTip,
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
                    currency: widget.currency,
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
          deleteLabel: widget.onDelete == null ? null : l.delete,
          onCancel: () => closePopup(context),
          onDelete: widget.onDelete == null ? null : _delete,
          onSubmit: _save,
        ),
      ],
    );
  }
}

/// "new Category" (refreshed look): an emoji box and a name, then Cancel
/// and Save. Closes with the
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
    final emojiMissing = _showErrors && _emoji == null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(sentenceCase(l.newCategory), textAlign: TextAlign.center, style: RefreshTokens.title(context)),
          const SizedBox(height: RefreshTokens.sheetPadding),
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
          const SizedBox(height: RefreshTokens.sheetPadding),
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

/// The Date box (Settings-20, -22, refreshed look): filled, radius 12,
/// at least 112×48; caption "Date" in the secondary text size and the day
/// in the language's short date with the month as a word (Nov 23, 2026;
/// 23. Nov. 2026). Tapping it opens the date picker, from
/// 2000 to today.
class DateBox extends StatelessWidget {
  const DateBox({super.key, required this.day, required this.onChanged, this.today});

  final DateTime day;
  final ValueChanged<DateTime> onChanged;

  /// For tests.
  final DateTime? today;

  static const size = Size(112, RefreshTokens.minTarget);
  static const _padding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);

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
    // The month as a word, so 11/23 and 23/11 can't be confused; in the
    // language of the date picker it opens.
    final formatted = MaterialLocalizations.of(context).formatShortDate(day);
    final radius = BorderRadius.circular(RefreshTokens.controlRadius);
    final fill = RefreshColors.field(context);
    return Semantics(
      button: true,
      label: l.date,
      value: formatted,
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _pick(context),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: size.width, minHeight: size.height),
            child: Padding(
              padding: _padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.date, style: RefreshTokens.meta(context, on: fill)?.copyWith(height: 1.2)),
                  Text(formatted, style: RefreshTokens.body(context, weight: FontWeight.w500)?.copyWith(height: 1.25)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The square "+" box before the tip title (Settings-22, refreshed look):
/// filled, 48×48, radius 12, a line + until an emoji is picked. Opens the
/// emoji grid and then shows the emoji picked.
class EmojiBox extends StatelessWidget {
  const EmojiBox({super.key, required this.emoji, required this.label, required this.onPicked, this.error = false});

  final String? emoji;
  final String label;
  final ValueChanged<String> onPicked;

  /// Drawn with the error border.
  final bool error;

  static const size = Size.square(RefreshTokens.minTarget);

  /// Between the box and the title.
  static const gap = RefreshTokens.cardGap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(RefreshTokens.controlRadius);
    final fill = RefreshColors.field(context);
    final emoji = this.emoji;
    return Semantics(
      button: true,
      label: label,
      value: emoji,
      excludeSemantics: true,
      child: Builder(
        builder:
            (anchor) => Material(
              color: fill,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: error ? BorderSide(color: scheme.error, width: RefreshTokens.focusBorderWidth) : BorderSide.none,
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () async {
                  final picked = await showEmojiGrid(anchor, selected: emoji);
                  if (picked != null) onPicked(picked);
                },
                child: SizedBox.fromSize(
                  size: size,
                  child: Center(
                    child:
                        emoji == null
                            ? Icon(Icons.add_rounded, size: 24, color: RefreshColors.meta(context, on: fill))
                            : EmojiText(emoji, size: 26),
                  ),
                ),
              ),
            ),
      ),
    );
  }
}

/// The fixed emoji grid under [anchor]: 6 by 5, in the menus' raised box;
/// the picked emoji on a tonal cell. Null when closed without a pick.
Future<String?> showEmojiGrid(BuildContext anchor, {String? selected}) {
  return showCommunityDropdown<String>(
    anchor,
    builder: (menuContext) {
      final background = CommunityMenuFrame.background(menuContext);
      final cellRadius = BorderRadius.circular(RefreshTokens.controlRadius - 4);
      return Material(
        color: background,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
          side: BorderSide(color: RefreshColors.faintBorder(menuContext)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: _emojiCell * 6,
            child: Wrap(
              children: [
                for (final emoji in pickableEmoji)
                  Semantics(
                    selected: emoji == selected,
                    child: Material(
                      color: emoji == selected ? RefreshColors.tonal(menuContext, on: background) : Colors.transparent,
                      borderRadius: cellRadius,
                      child: InkWell(
                        borderRadius: cellRadius,
                        onTap: () => closePopup(menuContext, emoji),
                        child: SizedBox.square(dimension: _emojiCell, child: Center(child: EmojiText(emoji, size: 26))),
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

/// One cell of the emoji grid: 44, so six fit across a 320 px phone.
const _emojiCell = 44.0;

/// An amount in [currency] with 💰, in [color] (red costs, green tips).
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    required this.label,
    required this.color,
    this.errorText,
  });

  final TextEditingController controller;

  /// A lowercase ISO code; its symbol follows the amount.
  final String currency;
  final String label;
  final Color color;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    // Red costs and green tips, raised to 4.5:1 on the filled field.
    final color = RefreshColors.readable(
      this.color,
      Theme.of(context).colorScheme.onSurface,
      RefreshColors.field(context),
      4.5,
    );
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
        suffixText: currencySymbol(currency),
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
              child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(RefreshTokens.controlRadius)),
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
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        errorMessage(CommunityLocalizations.of(context), error),
        textAlign: TextAlign.center,
        style: RefreshTokens.body(
          context,
          color: RefreshColors.readable(scheme.error, scheme.onSurface, RefreshColors.sheet(context), 4.5),
        ),
      ),
    );
  }
}

/// Title and fields of an add sheet (refreshed look), scrolling above the
/// keyboard.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.listenable, required this.children});

  final String title;
  final Listenable listenable;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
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
          child: ListenableBuilder(
            listenable: listenable,
            builder:
                (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(sentenceCase(title), textAlign: TextAlign.center, style: RefreshTokens.title(context)),
                    ...children,
                  ],
                ),
          ),
        ),
      ),
    );
  }
}

/// Cents of a typed amount, or null when blank, zero or not an amount.
int? _amountCents(String text) {
  final parsed = parseCostCents(text);
  final cents = parsed.cents;
  return parsed.valid && cents != null && cents > 0 && cents <= maxCostCents ? cents : null;
}

DateTime _dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);

/// Asks "[title]" with Delete and Keep, then runs [delete] behind the
/// loading dialog and closes the sheet when it worked. Returns its error.
Future<AppError?> _confirmAndRun(BuildContext context, String title, Future<AppError?> Function() delete) async {
  final l = CommunityLocalizations.of(context);
  final confirmed = await showCommunityConfirm(context, title: title, confirmLabel: l.delete, cancelLabel: l.keep);
  if (!confirmed || !context.mounted) return null;
  final error = await runWithLoading(context, delete);
  if (error == null && context.mounted) closePopup(context);
  return error;
}
