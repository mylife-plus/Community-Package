import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/data/models/costs_tips.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/features/costs_tips/presentation/costs_tips_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/feedback_json.dart';
import '../helpers/localized_app.dart';

void main() {
  // Johannes, M2 test: a long cost description was cut off.
  final description = 'Server, domain and mail for the whole year, paid at once '.padRight(100, 'x');
  final cost = ManualCost.fromJson({
    'id': 1,
    'date': '2026-11-02',
    'description': description,
    'amountCents': 123456,
    'category': {'id': 1, 'emoji': '🔄', 'name': 'Maintenance and hosting for every app'},
  });

  for (final code in communityLanguages) {
    testWidgets('$code at 320 px: a long cost description wraps in full', (tester) async {
      await pumpLocalized(
        tester,
        Material(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ManualCostRow(cost: cost, currency: 'usd', onTap: () {}),
              const SizedBox(height: 12),
              FeedbackCard(item: FeedbackItem.fromJson(feedbackJson(3, costCents: 5000))),
            ],
          ),
        ),
        locale: code,
        size: const Size(320, 900),
      );
      expect(tester.takeException(), isNull);
      final text = find.text(description);
      expect(text, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: text, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.getSize(text).height, greaterThan(60));

      // The feedback card's spacing: the text starts 48 down and 16 in on
      // both cards.
      final costCard = tester.getRect(find.byType(ManualCostRow));
      final feedbackCard = tester.getRect(find.byType(FeedbackCard));
      final feedbackText = tester.getRect(find.text('Feedback 3'));
      expect(tester.getRect(text).top - costCard.top, feedbackText.top - feedbackCard.top);
      expect(tester.getRect(text).left - costCard.left, feedbackText.left - feedbackCard.left);
    });
  }
}
