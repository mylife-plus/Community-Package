import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/core/widgets/notice_popup.dart';
import 'package:community_package/src/data/models/block_info.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/data/models/moderation_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// The notice shows the deleted feedback or comment as its card: the type
/// (💬 for a comment) and the number at the top left, the age at the top
/// right, the text, a Problem with its screen and steps; no comments or
/// hearts.
void main() {
  final posted = DateTime.utc(2026, 12, 15, 9);
  final now = DateTime.utc(2026, 12, 18, 9);

  Future<void> show(WidgetTester tester, Map<String, dynamic> json, {ThemeData? theme}) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        localizationsDelegates: const [
          CommunityLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: NoticePopup(notice: ModerationNotice.fromJson(json), now: now)),
      ),
    );
  }

  Map<String, dynamic> notice({String targetType = 'feedback', String text = 'Off topic', Map<String, dynamic>? more}) => {
    'id': 4,
    'targetType': targetType,
    'feedbackNumber': 12,
    'targetText': text,
    'reason': 'unrelated',
    'note': null,
    'until': null,
    ...?more,
  };

  test('reads the type, the posting time and a Problem\'s fields', () {
    final read = ModerationNotice.fromJson(
      notice(
        more: {
          'feedbackType': 'problem',
          'postedAt': posted.toIso8601String(),
          'description': 'It crashes',
          'steps': ['Tap plus', 'Tap save'],
          'screenPath': 'Inventory > Sell Item',
          'osVersion': 'iOS 18.2',
          'appVersion': '1.0.7',
          'deviceModel': 'iPhone 15',
        },
      ),
    );
    expect(read.feedbackType, FeedbackType.problem);
    expect(read.postedAt, posted);
    expect(read.steps, ['Tap plus', 'Tap save']);
    expect(read.screenPath, 'Inventory > Sell Item');
    expect(ModerationNotice.fromJson(notice(more: {'feedbackType': 'poll'})).feedbackType, isNull);
  });

  for (final (type, emoji) in [('idea', '💡'), ('improvement', '🛠️')]) {
    testWidgets('a deleted $type: its card with $emoji, #12 and the age, no counts', (tester) async {
      await show(tester, notice(text: 'Dark mode please', more: {'feedbackType': type, 'postedAt': posted.toIso8601String()}));
      final card = find.byType(FeedbackCard);
      expect(card, findsOneWidget);
      expect(tester.widget<FeedbackCard>(card).showCounts, isFalse);
      expect(find.descendant(of: card, matching: find.text(emoji)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('#12')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('3d ago')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Dark mode please')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.textContaining('💬')), findsNothing);
      expect(find.descendant(of: card, matching: find.textContaining('❤️')), findsNothing);
      // #12 top left, the age top right, on one line.
      final number = tester.getRect(find.text('#12'));
      final age = tester.getRect(find.text('3d ago'));
      expect(number.center.dy, closeTo(age.center.dy, 1));
      expect(number.left, lessThan(age.left));
    });
  }

  testWidgets('a deleted Problem: its description, screen, steps and device line', (tester) async {
    await show(
      tester,
      notice(
        text: 'It crashes\n\n1. Tap plus\n2. Tap save',
        more: {
          'feedbackType': 'problem',
          'postedAt': posted.toIso8601String(),
          'description': 'It crashes',
          'steps': ['Tap plus', 'Tap save'],
          'screenPath': 'Inventory > Sell Item',
          'osVersion': 'iOS 18.2',
          'appVersion': '1.0.7',
          'deviceModel': 'iPhone 15',
        },
      ),
    );
    final card = find.byType(FeedbackCard);
    expect(find.descendant(of: card, matching: find.text('⚠️')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('It crashes')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('Inventory → Sell Item', findRichText: true)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('Tap plus', findRichText: true)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('iPhone 15')), findsOneWidget);
  });

  testWidgets('a deleted comment: 💬 and the number of the feedback it was on, the age and the text', (tester) async {
    await show(tester, notice(targetType: 'comment', text: 'Rude words', more: {'postedAt': posted.toIso8601String()}));
    expect(find.byType(FeedbackCard), findsNothing);
    expect(find.text('Your comment on #12'), findsOneWidget);
    expect(find.text('💬'), findsOneWidget);
    expect(find.text('#12'), findsOneWidget);
    expect(find.text('3d ago'), findsOneWidget);
    expect(find.text('Rude words'), findsOneWidget);
    expect(find.textContaining('❤️'), findsNothing);
  });

  testWidgets('a notice from before the backend kept it: the text only', (tester) async {
    await show(tester, notice(text: 'Old words'));
    expect(find.byType(FeedbackCard), findsNothing);
    expect(find.text('Your feedback #12'), findsOneWidget);
    expect(find.text('Old words'), findsOneWidget);
    expect(find.text('#12'), findsNothing);
  });

  for (final (name, theme) in [('dark', ThemeData.dark()), ('light', ThemeData.light())]) {
    testWidgets('a long Problem fits a small phone in $name mode', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates: const [
            CommunityLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: Scaffold(
            body: NoticePopup(
              now: now,
              notice: ModerationNotice(
                reason: BlockReason.hate,
                note: 'A long note ' * 10,
                until: now.add(const Duration(days: 3)),
                targetType: BlockTarget.feedback,
                targetText: 'x',
                feedbackNumber: 12,
                postedAt: posted,
                feedbackType: FeedbackType.problem,
                description: 'Long words ' * 40,
                steps: ['Step one ' * 10, 'Step two ' * 10],
                screenPath: 'Inventory > Sell Item > Add Item',
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
