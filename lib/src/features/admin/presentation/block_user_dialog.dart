import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/refresh_buttons.dart';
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
Future<BlockChoice?> showBlockUserDialog(BuildContext context) =>
    showCommunityDialog<BlockChoice>(context, builder: (_) => const BlockUserDialog());

/// The Violation popup (Settings-10, refreshed look): the broken rule, how
/// many days the author is blocked for, then Cancel (left) and a red
/// Delete (right) that blocks the author and deletes the content. Filled
/// fields, radius 12, 48 high buttons.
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
    // A dialog is a route: it doesn't inherit the screen's look.
    return CommunityRefresh(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final reason = _reason;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
      child: ListenableBuilder(
        listenable: _days,
        builder:
            (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ViolationTitle(title: l.violationTitle),
                const SizedBox(height: RefreshTokens.sheetPadding),
                Builder(
                  builder:
                      (anchor) => _ReasonField(
                        value: reason == null ? null : blockReasonLabel(l, reason),
                        errorText: _showErrors && reason == null ? l.pickViolation : null,
                        onTap: () => _pickReason(anchor),
                      ),
                ),
                const SizedBox(height: RefreshTokens.cardGap),
                _DaysField(controller: _days, errorText: _showErrors && _validDays == null ? l.invalidBlockDays : null),
                const SizedBox(height: RefreshTokens.sheetPadding),
                RefreshButtonPair(
                  start: RefreshButton(
                    label: l.cancel,
                    kind: RefreshButtonKind.secondary,
                    onPressed: () => closePopup(context),
                  ),
                  end: RefreshButton(label: l.delete, kind: RefreshButtonKind.destructive, onPressed: _confirm),
                ),
              ],
            ),
      ),
    );
  }
}

/// The hint words ("Select Violation", "Block User for"): body size in
/// the secondary text colour on the field.
TextStyle? _fieldHintStyle(BuildContext context) =>
    RefreshTokens.body(context, color: RefreshColors.meta(context, on: RefreshColors.field(context)));

/// Between a field's icon and its text.
const _iconGap = 12.0;

/// The refreshed field with [icon] before the text.
InputDecoration _fieldDecoration(
  BuildContext context, {
  required Widget icon,
  required String hint,
  String? errorText,
  TextStyle? hintStyle,
  Widget? prefixText,
  Widget? suffix,
}) {
  const padding = RefreshTokens.fieldPadding;
  return CommunityTextField.refreshedDecoration(context, hint: hint, errorText: errorText).copyWith(
    hintStyle: hintStyle ?? _fieldHintStyle(context),
    prefixIcon: Padding(
      padding: EdgeInsets.only(left: padding.left, right: prefixText == null ? _iconGap : 0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          if (prefixText != null) ...[const SizedBox(width: _iconGap), prefixText],
        ],
      ),
    ),
    prefixIconConstraints: const BoxConstraints(),
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(),
    contentPadding: EdgeInsets.fromLTRB(0, padding.top, suffix == null ? padding.right : 0, padding.bottom),
  );
}

/// "Select Violation": opens the list of rules.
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
              hint: sentenceCase(l.selectViolation),
              errorText: errorText,
              suffix: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.expand_more_rounded,
                  size: RefreshTokens.iconSize,
                  color: RefreshColors.meta(context, on: RefreshColors.field(context)),
                ),
              ),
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

/// "Block User for  N d" in one field, on one line: the words stay, the
/// number is typed at the end in the theme's primary colour.
class _DaysField extends StatelessWidget {
  const _DaysField({required this.controller, required this.errorText});

  final TextEditingController controller;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fill = RefreshColors.field(context);
    final numberStyle = RefreshTokens.body(
      context,
      weight: FontWeight.w600,
      color: RefreshColors.readable(scheme.primary, scheme.onSurface, fill, 4.5),
    );
    // The person icon in the block colour, at 3:1 on the field.
    final person = RefreshColors.readable(CommunityColors.of(context).blockUser, scheme.onSurface, fill, 3);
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
              icon: Icon(Icons.person_outline_rounded, size: RefreshTokens.iconSize, color: person),
              hint: '0',
              hintStyle: numberStyle,
              errorText: errorText,
              prefixText: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (constraints.maxWidth - _textLeft - _numberRoom).clamp(0, double.infinity),
                ),
                child: Text(sentenceCase(l.blockUserFor), maxLines: 2, style: _fieldHintStyle(context)),
              ),
              suffix: Padding(
                padding: const EdgeInsets.only(left: 4, right: 16),
                child: Text(l.daysUnit, style: numberStyle),
              ),
            ),
          ),
    );
  }

  /// The field's padding, the icon and the gap before the words.
  static const _textLeft = 16 + RefreshTokens.iconSize + _iconGap;

  /// Room kept for three digits, the unit and the right padding.
  static const _numberRoom = 80.0;
}
