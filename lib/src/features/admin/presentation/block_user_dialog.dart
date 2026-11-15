import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_icons.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_button.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/violation_popup_parts.dart';
import '../../../data/models/block_info.dart';

/// Longest block the backend accepts, in days. There is no permanent block.
const maxBlockDays = 365;

/// What the admin chose in [BlockUserDialog].
class BlockChoice {
  const BlockChoice({required this.reason, required this.days});

  final BlockReason reason;
  final int days;
}

/// Opens [BlockUserDialog]. Null when the admin cancels.
Future<BlockChoice?> showBlockUserDialog(BuildContext context) => showCommunityDialog<BlockChoice>(
  context,
  horizontalInset: ViolationPopupMetrics.screenInset,
  // Settings-10: the popup has the screen's colour, not the cards'.
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  builder: (_) => const BlockUserDialog(),
);

/// The Violation popup (Settings-10): the broken rule, how many days the
/// author is blocked for, and a red "delete" that blocks the author and
/// deletes the content.
class BlockUserDialog extends StatefulWidget {
  const BlockUserDialog({super.key});

  @override
  State<BlockUserDialog> createState() => _BlockUserDialogState();
}

class _BlockUserDialogState extends State<BlockUserDialog> {
  BlockReason? _reason;
  final _days = TextEditingController();
  bool _showErrors = false;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  int? get _validDays {
    final days = int.tryParse(_days.text);
    return days != null && days >= 1 && days <= maxBlockDays ? days : null;
  }

  Future<void> _pickReason(BuildContext anchor) async {
    final l = CommunityLocalizations.of(context);
    final picked = await showCommunityDropdown<BlockReason>(
      anchor,
      builder:
          (menuContext) => CommunityMenuFrame(
            children: [
              for (final reason in BlockReason.values)
                CommunityMenuRow(
                  label: Text(blockReasonLabel(l, reason)),
                  selected: _reason == reason,
                  onTap: () => closePopup(menuContext, reason),
                ),
            ],
          ),
    );
    if (picked != null && mounted) setState(() => _reason = picked);
  }

  void _confirm() {
    final reason = _reason;
    final days = _validDays;
    if (reason == null || days == null) {
      setState(() => _showErrors = true);
      return;
    }
    closePopup(context, BlockChoice(reason: reason, days: days));
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final reason = _reason;
    return SingleChildScrollView(
      padding: ViolationPopupMetrics.padding,
      child: ListenableBuilder(
        listenable: _days,
        builder:
            (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ViolationTitle(title: l.violationTitle),
                const SizedBox(height: ViolationPopupMetrics.titleGap),
                Builder(
                  builder:
                      (anchor) => _ReasonField(
                        value: reason == null ? null : blockReasonLabel(l, reason),
                        errorText: _showErrors && reason == null ? l.pickViolation : null,
                        onTap: () => _pickReason(anchor),
                      ),
                ),
                const SizedBox(height: ViolationPopupMetrics.fieldGap),
                _DaysField(controller: _days, errorText: _showErrors && _validDays == null ? l.invalidBlockDays : null),
                const SizedBox(height: ViolationPopupMetrics.buttonsGap),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: ViolationPopupMetrics.buttonSpacing,
                  runSpacing: 12,
                  children: [
                    CommunityButton(label: l.delete, destructive: true, onPressed: _confirm),
                    CommunityButton(label: l.cancel, onPressed: () => closePopup(context)),
                  ],
                ),
              ],
            ),
      ),
    );
  }
}

/// Settings-10: the field words are 16 Medium #909090.
TextStyle? _fieldHintStyle(BuildContext context) => CommunityTextField.hintStyle(context)?.copyWith(
  fontSize: ViolationPopupMetrics.fieldFontSize,
  fontWeight: FontWeight.w500,
  color: CommunityColors.caption(context),
);

/// The text-field look at the popup's sizes, with [icon] at [iconLeft] and
/// the text at [ViolationPopupMetrics.fieldTextLeft].
InputDecoration _fieldDecoration(
  BuildContext context, {
  required Widget icon,
  required double iconLeft,
  required double iconWidth,
  required String hint,
  String? errorText,
  TextStyle? hintStyle,
  Widget? prefixText,
  Widget? suffix,
}) {
  // Material 3 adds 4 between a prefix icon and the input
  // (InputDecorator's prefixToInputGap, flutter/lib/src/material/input_decorator.dart),
  // so the text starts at Figma's offset only without it.
  final inputGap = Theme.of(context).useMaterial3 ? 4.0 : 0.0;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(ViolationPopupMetrics.fieldRadius),
    borderSide: BorderSide(color: color),
  );
  final idle = border(CommunityColors.commentFieldBorder(context));
  final error = border(Theme.of(context).colorScheme.error);
  return CommunityTextField.decoration(context, hint: hint, errorText: errorText).copyWith(
    enabledBorder: idle,
    disabledBorder: idle,
    focusedBorder: border(Theme.of(context).colorScheme.primary),
    errorBorder: error,
    focusedErrorBorder: error,
    hintStyle: hintStyle ?? _fieldHintStyle(context),
    prefixIcon: Padding(
      padding: EdgeInsets.only(left: iconLeft),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          SizedBox(
            width: ViolationPopupMetrics.fieldTextLeft - iconLeft - iconWidth - (prefixText == null ? inputGap : 0),
          ),
          if (prefixText != null) prefixText,
        ],
      ),
    ),
    prefixIconConstraints: const BoxConstraints(),
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(),
    // The 20 px line in the middle of the 45 px box.
    contentPadding: EdgeInsets.fromLTRB(0, 12.5, suffix == null ? ViolationPopupMetrics.fieldRight : 0, 12.5),
    constraints: const BoxConstraints(minHeight: ViolationPopupMetrics.fieldHeight),
  );
}

/// "select Violation": opens the list of rules.
class _ReasonField extends StatelessWidget {
  const _ReasonField({required this.value, required this.errorText, required this.onTap});

  final String? value;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final value = this.value;
    return Semantics(
      button: true,
      label: l.selectViolation,
      value: value,
      excludeSemantics: true,
      // The ripple sits on a clear layer above the box: under it, the
      // field's fill would hide it (same as the admin sheet's Progress box).
      child: Stack(
        children: [
          InputDecorator(
            decoration: _fieldDecoration(
              context,
              icon: const ViolationIcon(),
              iconLeft: ViolationPopupMetrics.octagonLeft,
              iconWidth: ViolationPopupMetrics.iconSize.width,
              hint: l.selectViolation,
              errorText: errorText,
            ),
            isEmpty: value == null,
            child: Text(
              value ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CommunityTextField.textStyle(context)?.copyWith(fontSize: ViolationPopupMetrics.fieldFontSize),
            ),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(ViolationPopupMetrics.fieldRadius)),
            ),
          ),
        ],
      ),
    );
  }
}

/// "block User for  N d" in one field, on one line: the words stay, the
/// number is typed at the end in the theme's primary colour.
class _DaysField extends StatelessWidget {
  const _DaysField({required this.controller, required this.errorText});

  final TextEditingController controller;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final numberStyle = CommunityTextField.textStyle(
      context,
    )?.copyWith(
      fontSize: ViolationPopupMetrics.fieldFontSize,
      fontWeight: FontWeight.w500,
      color: Theme.of(context).colorScheme.primary,
    );
    // The words take what the number and the unit leave, and wrap to a
    // second line in long languages instead of overflowing.
    return LayoutBuilder(
      builder:
          (context, constraints) => TextField(
            controller: controller,
            textAlign: TextAlign.end,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
            style: numberStyle,
            decoration: _fieldDecoration(
              context,
              icon: SvgPicture.asset(
                CommunityIcons.person,
                package: CommunityIcons.package,
                width: ViolationPopupMetrics.personSize.width,
                height: ViolationPopupMetrics.personSize.height,
                colorFilter: ColorFilter.mode(CommunityColors.of(context).blockUser, BlendMode.srcIn),
              ),
              iconLeft: ViolationPopupMetrics.personLeft,
              iconWidth: ViolationPopupMetrics.personSize.width,
              hint: '0',
              hintStyle: numberStyle,
              errorText: errorText,
              prefixText: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (constraints.maxWidth - ViolationPopupMetrics.fieldTextLeft - _numberRoom).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Text(l.blockUserFor, maxLines: 2, style: _fieldHintStyle(context)),
              ),
              suffix: Padding(
                padding: const EdgeInsets.only(left: 5, right: ViolationPopupMetrics.fieldRight),
                child: Text(l.daysUnit, style: numberStyle),
              ),
            ),
          ),
    );
  }

  /// Room kept for three digits, the unit and the right padding.
  static const _numberRoom = 80.0;
}
