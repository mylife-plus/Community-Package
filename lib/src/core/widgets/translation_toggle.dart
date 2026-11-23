import 'package:flutter/material.dart';

import '../l10n/community_localizations.dart';
import '../theme/community_tokens.dart';
import '../theme/refresh_style.dart';

/// "Show original" under a post or comment shown in the reader's language,
/// and "Show translation" once the original is on show. Not in Figma: a
/// text link (14 Light, link colour) with a 44 px high tap area. In the
/// refreshed look: 14 SemiBold in the link colour at 4.5:1 on the card, a
/// 48 px tap area and a ripple.
class TranslationToggle extends StatelessWidget {
  const TranslationToggle({super.key, required this.showingOriginal, required this.onTap});

  /// The text is shown as it was written.
  final bool showingOriginal;
  final VoidCallback onTap;

  /// Tap area height (Apple's 44 pt minimum).
  static const tapHeight = 44.0;

  /// The refreshed look's tap area (48, its touch target).
  static const refreshedTapHeight = RefreshTokens.minTarget;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final label = showingOriginal ? l.showTranslation : l.showOriginal;
    if (CommunityRefresh.of(context)) return _refreshed(context, label);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: tapHeight),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w300,
                color: CommunityColors.of(context).link,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _refreshed(BuildContext context, String label) {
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
            constraints: const BoxConstraints(minHeight: refreshedTapHeight),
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
