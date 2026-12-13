import 'dart:io';

import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/feedback_json.dart';
import '../helpers/localized_app.dart';

/// Loads Roboto from the Flutter SDK, so the widths below are the real
/// Android widths and not the test font's one em per letter.
Future<void> _loadRoboto() async {
  final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final file in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    final bytes = File('$fonts/$file').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadRoboto);

  Future<void> pumpCard(WidgetTester tester, Map<String, dynamic> json, String locale) => pumpLocalized(
    tester,
    Material(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RefreshTokens.screenPadding),
        child: Center(child: FeedbackCard(item: FeedbackItem.fromJson(json))),
      ),
    ),
    locale: locale,
    size: const Size(320, 640),
  );

  Finder inCard(Finder finder) => find.descendant(of: find.byType(FeedbackCard), matching: finder);
  Finder startsWith(String text) =>
      inCard(find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().startsWith(text)));

  void expectNothingCut(WidgetTester tester) {
    for (final paragraph in tester.renderObjectList<RenderParagraph>(inCard(find.byType(RichText)))) {
      expect(paragraph.didExceedMaxLines, isFalse, reason: paragraph.text.toPlainText());
    }
    expect(tester.takeException(), isNull);
  }

  for (final locale in communityLanguages) {
    testWidgets('$locale at 320: "in progress", a cost and the counts fit on one line', (tester) async {
      await pumpCard(
        tester,
        feedbackJson(1, status: 'in_progress', costCents: 125000, commentCount: 3, reactionCount: 12),
        locale,
      );

      final status = tester.getRect(inCard(find.text('💪')));
      final cost = tester.getRect(startsWith('💰'));
      final comments = tester.getRect(inCard(find.text('💬')));
      final heart = tester.getRect(startsWith('❤️'));
      for (final part in [cost, comments, heart]) {
        expect((part.center.dy - status.center.dy).abs(), lessThan(4));
      }
      expect(cost.left, greaterThan(status.right));
      expect(comments.left, greaterThan(cost.right));
      expectNothingCut(tester);
    });
  }

  // Johannes, round 3: a bit more room between status and cost, and
  // between the comments and the heart.
  testWidgets('12 between the status and the cost, and between 💬 and the heart', (tester) async {
    await pumpCard(
      tester,
      feedbackJson(1, status: 'in_progress', costCents: 125000, commentCount: 3, reactionCount: 12),
      'en',
    );
    final status = tester.getRect(inCard(find.text('in progress')));
    final cost = tester.getRect(startsWith('💰'));
    expect(cost.left - status.right, closeTo(12, 0.5));
    final comments = tester.getRect(inCard(find.text('3')));
    final heartPill = tester.getRect(inCard(find.byType(AnimatedContainer)));
    expect(heartPill.left - comments.right, closeTo(12, 0.5));
  });

  testWidgets('a cost too long for one line moves the counts under it, uncut', (tester) async {
    await pumpCard(
      tester,
      feedbackJson(1, status: 'in_progress', costCents: 123456789900, commentCount: 12345, reactionCount: 123456),
      'de',
    );

    final cost = tester.getRect(startsWith('💰'));
    final comments = tester.getRect(inCard(find.text('💬')));
    expect(comments.top, greaterThanOrEqualTo(cost.bottom));
    expectNothingCut(tester);
  });
}
