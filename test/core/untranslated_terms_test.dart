import 'package:community_package/community_package.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Tip", "Tips" and "Community App" are names, not words to translate:
/// every language shows them in English.
void main() {
  const languages = ['en', 'de', 'es', 'fr', 'pt'];
  // The words the languages used before, in any case.
  final translatedTip = RegExp('trinkgeld|propina|pourboire|gorjeta', caseSensitive: false);
  final translatedApp = RegExp('community-app|app de la comunidad|app communautaire|app da comunidade', caseSensitive: false);

  for (final language in languages) {
    test('$language keeps Tip, Tips and Community App in English', () {
      final l = CommunityLocalizations.forLocale(Locale(language));
      expect(l.communityTitle, 'Community App');
      expect(l.tipsTab, 'Tips');
      expect(l.tipAmount, 'Tip');
      final tipLabels = [
        l.costsTips,
        l.giveTip,
        l.tipButton,
        l.emptyTipsTitle,
        l.emptyTipsBody,
        l.tipsJustChecked,
        l.tipsCheckFailed,
        l.addTip,
        l.deleteTipTitle,
      ];
      for (final label in tipLabels) {
        expect(label, contains(RegExp('Tips?', caseSensitive: false)));
        expect(label, isNot(contains(translatedTip)));
        expect(label, isNot(contains(translatedApp)));
      }
    });
  }
}
