import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';
import 'refresh_buttons.dart';

/// The buttons at the bottom of a form: Cancel (outlined) and Save (filled,
/// with a check) side by side, stacked when a label doesn't fit half the
/// width; an optional Delete, and for the admin an
/// optional Block (the author), on their own row below, in the error
/// colour, away from Save, on the same two-column grid.
/// A null [onSubmit] shows Save disabled and ignores taps.
class CommunityFormActions extends StatelessWidget {
  const CommunityFormActions({
    super.key,
    required this.cancelLabel,
    required this.submitLabel,
    required this.onCancel,
    required this.onSubmit,
    this.deleteLabel,
    this.onDelete,
    this.blockLabel,
    this.onBlock,
  });

  /// How far a snackbar must rise to clear these buttons, on a form that
  /// keeps them at the bottom of its body with
  /// [CommunityTokens.actionsBottomGap] under them. A floating snackbar
  /// already sits above the bottom inset (Scaffold's layout), so only the
  /// part of the gap that the inset doesn't cover is added.
  static double snackBarClearance(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return RefreshTokens.minTarget + math.max(0.0, CommunityTokens.actionsBottomGap - inset);
  }

  final String cancelLabel;
  final String submitLabel;
  final VoidCallback? onCancel;
  final VoidCallback? onSubmit;

  /// Delete, on the row under Cancel and Save. Hidden when null.
  final String? deleteLabel;
  final VoidCallback? onDelete;

  /// Block, before Delete (admin). Hidden when null.
  final String? blockLabel;
  final VoidCallback? onBlock;

  @override
  Widget build(BuildContext context) {
    final onDelete = this.onDelete;
    final onBlock = this.onBlock;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Side by side while both labels fit half the width; on a
            // small phone in a long language Save first loses its check,
            // then both go full width, stacked (as RefreshButtonPair).
            final half = (constraints.maxWidth - _gridGap) / 2;
            final cancelFits = RefreshButton.contentWidth(context, cancelLabel) <= half;
            final withIcon = RefreshButton.contentWidth(context, submitLabel, hasIcon: true) <= half;
            final side = cancelFits && (withIcon || RefreshButton.contentWidth(context, submitLabel) <= half);
            final cancel = RefreshButton(label: cancelLabel, onPressed: onCancel, kind: RefreshButtonKind.secondary);
            final submit = RefreshButton(
              label: submitLabel,
              onPressed: onSubmit,
              icon: withIcon || !side ? Icons.check_rounded : null,
            );
            if (!side) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [cancel, const SizedBox(height: _gridGap), submit],
              );
            }
            return Row(
              children: [
                Expanded(child: cancel),
                const SizedBox(width: _gridGap),
                Expanded(child: submit),
              ],
            );
          },
        ),
        if (onDelete != null || onBlock != null) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final buttons = [
                if (onBlock != null)
                  (blockLabel ?? '', onBlock, Icons.block_rounded),
                if (onDelete != null)
                  (deleteLabel ?? '', onDelete, Icons.delete_outline_rounded),
              ];
              Widget button((String, VoidCallback, IconData) b) => RefreshButton(
                label: b.$1,
                onPressed: b.$2,
                kind: RefreshButtonKind.destructive,
                icon: b.$3,
              );
              // On the same grid as Cancel and Save: two halves, or full
              // width when there is one button or a label doesn't fit half.
              final half = (constraints.maxWidth - _gridGap) / 2;
              final fits = buttons.length == 2 &&
                  buttons.every((b) => RefreshButton.contentWidth(context, b.$1, hasIcon: true) <= half);
              if (fits) {
                return Row(
                  children: [
                    Expanded(child: button(buttons[0])),
                    const SizedBox(width: _gridGap),
                    Expanded(child: button(buttons[1])),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < buttons.length; i++) ...[
                    if (i > 0) const SizedBox(height: _gridGap),
                    button(buttons[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// The gap between the buttons, across and down.
const _gridGap = 12.0;
