import 'package:flutter/material.dart';

import '../l10n/community_localizations.dart';
import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';

/// "Show original" under a post or comment shown in the reader's language,
/// and "Show translation" once the original is on show. Not in Figma: 14
/// SemiBold in the link colour at 4.5:1 on the card, a 48 px tap area and a
/// ripple.
class TranslationToggle extends StatelessWidget {
  const TranslationToggle({super.key, required this.showingOriginal, required this.onTap});

  /// The text is shown as it was written.
  final bool showingOriginal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final label = showingOriginal ? l.showTranslation : l.showOriginal;
    final scheme = Theme.of(context).colorScheme;
    final card = RefreshColors.card(context);
    final color = RefreshColors.readable(CommunityColors.of(context).link, scheme.onSurface, card, 4.5);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        heightFactor: 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: RefreshTokens.minTarget),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
