import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../core/widgets/emoji_text.dart';
import '../domain/screen_tree.dart';

/// Every screen of the app as one indented list. Tapping a row, parent rows
/// included, closes the sheet with that screen; dragging it down closes it
/// with null.
class ScreenPickerSheet extends StatelessWidget {
  const ScreenPickerSheet({super.key, required this.screens, this.selected});

  final List<ScreenChoice> screens;
  final ScreenChoice? selected;

  /// The title at 17 under the handle, the screens in one card (radius 16,
  /// a faint edge), 24 from the sheet's sides.
  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final border = RefreshColors.faintBorder(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(RefreshTokens.sheetPadding, 4, RefreshTokens.sheetPadding, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const EmojiText('📲', size: 20),
              const SizedBox(width: 8),
              Flexible(child: Text(sentenceCase(l.selectScreen), style: RefreshTokens.title(context))),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              RefreshTokens.sheetPadding,
              0,
              RefreshTokens.sheetPadding,
              RefreshTokens.sheetPadding + MediaQuery.paddingOf(context).bottom,
            ),
            child: Material(
              color: RefreshColors.card(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
                side: BorderSide(color: border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < screens.length; i++) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: border),
                    _ScreenRow(
                      choice: screens[i],
                      selected: screens[i] == selected,
                      onTap: () => closePopup(context, screens[i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScreenRow extends StatelessWidget {
  const _ScreenRow({required this.choice, required this.selected, required this.onTap});

  final ScreenChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  /// At least 48 high, indented by depth, the chosen screen on a tonal
  /// background with a primary tick.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = RefreshColors.card(context);
    final background = selected ? RefreshColors.tonal(context, on: card) : card;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: background,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: RefreshTokens.minTarget),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                RefreshTokens.cardPadding + choice.depth * CommunityTokens.screenIndent,
                10,
                12,
                10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      choice.label(context),
                      // Top-level screens stand out from the screens under them.
                      style: RefreshTokens.body(context, weight: choice.depth == 0 ? FontWeight.w600 : FontWeight.w400),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: RefreshColors.readable(scheme.primary, scheme.onSurface, background, 3),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
