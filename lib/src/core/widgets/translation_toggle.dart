import 'package:flutter/material.dart';

import '../l10n/community_localizations.dart';
import '../theme/community_tokens.dart';

/// "Show original" under a post or comment shown in the reader's language,
/// and "Show translation" once the original is on show. Not in Figma: a
/// text link (14 Light, link colour) with a 44 px high tap area.
class TranslationToggle extends StatelessWidget {
  const TranslationToggle({super.key, required this.showingOriginal, required this.onTap});

  /// The text is shown as it was written.
  final bool showingOriginal;
  final VoidCallback onTap;

  /// Tap area height (Apple's 44 pt minimum).
  static const tapHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final label = showingOriginal ? l.showTranslation : l.showOriginal;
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
}
