import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/refresh_style.dart';

/// The text field of the forms: one line at first, growing with the text.
class CommunityTextField extends StatelessWidget {
  const CommunityTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLength,
    this.enabled = true,
    this.leading,
    this.label,
    this.errorText,
    this.keyboardType,
    this.obscureText = false,
    this.autofillHints,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.autofocus = false,
    this.suffixText,
  });

  /// The counter shows from this share of [maxLength] on: 80 of 100, 400
  /// of 500.
  static const counterFrom = 0.8;

  /// Not tuned yet: lines the field grows to before it scrolls.
  static const maxLines = 8;

  final TextEditingController controller;
  final String hint;
  final int? maxLength;
  final bool enabled;

  /// Always shown before the text and the hint, like the 📲 on the screen
  /// field. A `prefix` would show only while focused or filled.
  final Widget? leading;

  /// Shown small above the text once the field has text, like Figma's
  /// filled admin fields (Settings-13). The hint shows while it is empty.
  final String? label;

  /// Shown under the field in the error colour.
  final String? errorText;

  /// Null keeps the multiline text keyboard. Any other keyboard makes the
  /// field a single line.
  final TextInputType? keyboardType;

  /// For passwords: single line, the text hidden.
  final bool obscureText;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// After the text, for example a currency.
  final String? suffixText;

  bool get _singleLine => obscureText || keyboardType != null;

  /// The typed text.
  static TextStyle? textStyle(BuildContext context) => RefreshTokens.body(context);

  static TextStyle? hintStyle(BuildContext context) =>
      RefreshTokens.body(context, color: RefreshColors.meta(context, on: RefreshColors.field(context)));

  /// The count, shown only close to the limit.
  static Widget? counter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) {
    if (maxLength == null || currentLength < maxLength * counterFrom) return null;
    return Text(
      '$currentLength / $maxLength',
      style: RefreshTokens.meta(context, on: Theme.of(context).scaffoldBackgroundColor),
    );
  }

  /// The look of the field, also used by boxes that only look like one,
  /// such as the admin's Progress box, so both have the same height:
  /// filled, no border until focused, then the primary colour at 1.5.
  /// Every part is set, so a host's InputDecorationTheme can't add a
  /// second box.
  static InputDecoration decoration(
    BuildContext context, {
    required String hint,
    String? label,
    Widget? leading,
    String? errorText,
    String? suffixText,
    EdgeInsets padding = RefreshTokens.fieldPadding,
    Widget? suffixIcon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final fill = RefreshColors.field(context);
    OutlineInputBorder border(Color color, [double width = RefreshTokens.focusBorderWidth]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
      borderSide: color == Colors.transparent ? BorderSide.none : BorderSide(color: color, width: width),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: hintStyle(context),
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      labelStyle: hintStyle(context),
      floatingLabelStyle: RefreshTokens.meta(context, on: fill),
      errorText: errorText,
      suffixText: suffixText,
      suffixStyle: textStyle(context),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(minWidth: RefreshTokens.minTarget, minHeight: RefreshTokens.minTarget),
      errorMaxLines: 3,
      filled: true,
      fillColor: fill,
      isDense: true,
      contentPadding: leading == null ? padding : padding.copyWith(left: 0),
      prefixIcon: leading == null
          ? null
          : Padding(padding: EdgeInsets.only(left: padding.left, right: 8), child: leading),
      prefixIconConstraints: const BoxConstraints(),
      constraints: const BoxConstraints(minHeight: RefreshTokens.minTarget),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      disabledBorder: border(Colors.transparent),
      focusedBorder: border(scheme.primary),
      errorBorder: border(scheme.error, 1),
      focusedErrorBorder: border(scheme.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      maxLength: maxLength,
      minLines: 1,
      maxLines: _singleLine ? 1 : maxLines,
      keyboardType: keyboardType ?? TextInputType.multiline,
      textCapitalization: _singleLine ? TextCapitalization.none : TextCapitalization.sentences,
      obscureText: obscureText,
      autocorrect: !_singleLine,
      enableSuggestions: !obscureText,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      style: textStyle(context),
      buildCounter: counter,
      decoration: decoration(
        context,
        hint: hint,
        label: label,
        leading: leading,
        errorText: errorText,
        suffixText: suffixText,
      ),
    );
  }
}
