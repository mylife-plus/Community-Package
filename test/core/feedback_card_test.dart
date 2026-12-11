import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/feedback_json.dart';
import '../helpers/host_themes.dart';

Map<String, dynamic> _problem({String? description = 'Nothing happens'}) => {
  ...feedbackJson(21, type: 'problem'),
  'text': 'Nothing happens\n\n1. Tap plus\n2. Add an item\n3. No item gets added',
  'screenPath': 'Inventory > Sell Item > Add Item',
  'steps': ['Tap plus', 'Add an item', 'No item gets added'],
  'description': description,
  'osVersion': 'iOS 17.4.1',
  'appVersion': '3.2.0',
  'deviceModel': 'iPhone 17 Pro',
};

void main() {
  Future<void> pumpCard(WidgetTester tester, Map<String, dynamic> json, {ThemeData? theme}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Material(child: FeedbackCard(item: FeedbackItem.fromJson(json))),
        ),
      );

  Finder richText(String text) => find.textContaining(text, findRichText: true);

  testWidgets('a Problem shows its path, description, steps and device', (tester) async {
    await pumpCard(tester, _problem());

    expect(find.text('#21'), findsOneWidget);
    expect(richText('Inventory → Sell Item → Add Item'), findsOneWidget);
    expect(find.text('Nothing happens'), findsOneWidget);
    expect(richText('1. Tap plus → 2. Add an item → 3. No item gets added'), findsOneWidget);
    expect(find.text('iOS 17.4.1  App 3.2.0  iPhone 17 Pro'), findsOneWidget);
    // The text repeats the description and steps, so it is not shown.
    expect(richText('\n\n1.'), findsNothing);
  });

  testWidgets('an Improvement shows its screen under the text; an Idea never does', (tester) async {
    await pumpCard(tester, {...feedbackJson(22, type: 'improvement'), 'screenPath': 'Inventory > Sell Item'});
    final text = tester.getRect(find.text('Feedback 22'));
    final path = richText('📲 Inventory → Sell Item');
    expect(path, findsOneWidget);
    expect(tester.getRect(path).top - text.bottom, 12);

    await pumpCard(tester, {...feedbackJson(23), 'screenPath': 'Inventory > Sell Item'});
    expect(richText('Inventory → Sell Item'), findsNothing);
    await pumpCard(tester, feedbackJson(24, type: 'improvement'));
    expect(richText('📲'), findsNothing);
  });

  testWidgets('the step numbers take the theme primary colour', (tester) async {
    final theme = ThemeData(colorScheme: const ColorScheme.dark(primary: Color(0xFF0088FF)));
    await pumpCard(tester, _problem(), theme: theme);

    final spans = <TextSpan>[];
    tester.widget<RichText>(richText('1. Tap plus').first).text.visitChildren((span) {
      if (span is TextSpan) spans.add(span);
      return true;
    });

    expect(spans.firstWhere((s) => s.text == '2. ').style?.color, const Color(0xFF0088FF));
    expect(spans.firstWhere((s) => s.text == 'Add an item').style?.color, isNull);
  });

  testWidgets('the optional description comes first, Medium, on a grey box', (tester) async {
    final theme = ThemeData.dark();
    await pumpCard(tester, _problem(), theme: theme);

    final text = find.text('Nothing happens');
    final description = tester.widget<Text>(text).style!;
    expect(description.color, theme.colorScheme.onSurface);
    expect(description.fontWeight, FontWeight.w500);
    final box = find.ancestor(of: text, matching: find.byType(DecoratedBox)).first;
    final decoration = tester.widget<DecoratedBox>(box).decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(12));
    final context = tester.element(text);
    expect(decoration.color, RefreshColors.field(context));
    expect(tester.getTopLeft(text).dy - tester.getTopLeft(box).dy, 12);
    final path = richText('Inventory → Sell Item → Add Item').first;
    expect(tester.getTopLeft(path).dy - tester.getBottomLeft(box).dy, 12);
    expect(tester.getTopLeft(richText('1. Tap plus').first).dy, greaterThan(tester.getBottomLeft(path).dy));
  });

  for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
    testWidgets('$name: the description reads at 4.5:1 on its box', (tester) async {
      await pumpCard(tester, _problem(), theme: theme);
      final text = find.text('Nothing happens');
      final box = find.ancestor(of: text, matching: find.byType(DecoratedBox)).first;
      final fill = (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).color!;
      expect(RefreshColors.contrast(tester.widget<Text>(text).style!.color!, fill), greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets('a Problem without a description shows path and steps', (tester) async {
    await pumpCard(tester, _problem(description: null));

    expect(richText('Inventory → Sell Item → Add Item'), findsOneWidget);
    expect(richText('1. Tap plus'), findsOneWidget);
    expect(find.text('Nothing happens'), findsNothing);
  });

  testWidgets('a Problem leaves out the device details it does not have', (tester) async {
    await pumpCard(tester, {..._problem(), 'osVersion': null, 'deviceModel': null});

    expect(find.text('App 3.2.0'), findsOneWidget);
  });

  testWidgets('a Problem without steps shows its text', (tester) async {
    await pumpCard(tester, {...feedbackJson(3, type: 'problem'), 'text': 'The app crashes'});

    expect(find.text('The app crashes'), findsOneWidget);
  });

  testWidgets('an Improvement shows only its text', (tester) async {
    await pumpCard(tester, feedbackJson(5, type: 'improvement'));

    expect(find.text('Feedback 5'), findsOneWidget);
    expect(richText('📲'), findsNothing);
  });

  testWidgets('the counts stay on the right with a status and a cost', (tester) async {
    Future<double> heartRight(Map<String, dynamic> json) async {
      await pumpCard(tester, json);
      return tester.getTopRight(find.textContaining('❤️', findRichText: true)).dx;
    }

    final plain = await heartRight(feedbackJson(9, reactionCount: 14, commentCount: 3));
    final full = await heartRight({
      ...feedbackJson(9, status: 'planned', reactionCount: 14, commentCount: 3),
      'costCents': 9000,
    });

    expect(full, plain);
  });

  testWidgets('a long cost ellipsizes instead of pushing the counts', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpCard(tester, {
      ...feedbackJson(9, status: 'in_progress', reactionCount: 140, commentCount: 30),
      'costCents': 123456789,
    });

    expect(tester.takeException(), isNull);
  });
}
