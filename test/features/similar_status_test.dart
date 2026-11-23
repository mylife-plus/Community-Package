import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/features/new_feedback/presentation/similar_feedback_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/host_themes.dart';
import '../helpers/localized_app.dart';

void main() {
  Future<void> show(WidgetTester tester, {required bool searching, String locale = 'en', ThemeData? theme}) =>
      pumpLocalized(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: RefreshTokens.screenPadding),
            child: SimilarFeedbackList(
              items: const [],
              searching: searching,
              none: !searching,
              onOpen: (_) {},
              onReact: (_) {},
            ),
          ),
        ),
        theme: theme,
        locale: locale,
        size: const Size(320, 568),
      );

  testWidgets('shows nothing with no cards, no search and no result', (tester) async {
    await pumpLocalized(
      tester,
      Scaffold(body: SimilarFeedbackList(items: const [], onOpen: (_) {}, onReact: (_) {})),
    );
    expect(find.byType(Text), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final locale in communityLanguages) {
    for (final searching in [true, false]) {
      testWidgets('$locale: ${searching ? 'searching' : 'no result'} line lays out at 320 px', (tester) async {
        await show(tester, searching: searching, locale: locale);
        final l = CommunityLocalizations.of(tester.element(find.byType(SimilarFeedbackList)));
        final line = find.text(searching ? l.similarSearching : l.noSimilarFeedback);
        expect(line, findsOneWidget);
        // A long translation wraps instead of overflowing.
        expect(tester.getRect(line).right, lessThanOrEqualTo(320 - RefreshTokens.screenPadding));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the line is a live region, so screen readers announce it', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, searching: false);
    expect(
      tester.getSemantics(find.text('No similar feedback found')),
      matchesSemantics(label: 'No similar feedback found', isLiveRegion: true),
    );
    handle.dispose();
  });

  for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
    testWidgets('$name: the line is quiet grey at 4.5:1 or more', (tester) async {
      await show(tester, searching: false, theme: theme);
      final line = find.text('No similar feedback found');
      final color = textColor(tester, line);
      final background = theme.scaffoldBackgroundColor;
      expect(RefreshColors.contrast(color, background), greaterThanOrEqualTo(4.5));
      expect(color, isNot(theme.colorScheme.onSurface));
    });
  }
}
