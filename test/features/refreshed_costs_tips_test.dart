import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/costs_tips/presentation/add_cost_tip_sheets.dart';
import 'package:community_package/src/features/costs_tips/presentation/costs_tips_screen.dart';
import 'package:community_package/src/features/costs_tips/presentation/emoji_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';
import '../helpers/host_themes.dart';
import '../helpers/localized_app.dart';

const _id = '0b5e7c2a-1111-4222-8333-444455556666';

Map<String, dynamic> _costs() => {
  'totalCents': 1234567 + 50,
  'items': [feedbackJson(2, costCents: 1234567, status: 'done'), feedbackJson(3, costCents: 50, status: 'planned')],
};

Map<String, dynamic> _tips() => {
  'totalCents': 99999 + 289,
  'items': [
    {'name': '☕️ A very long coffee tip name for testing', 'amountCents': 99999, 'createdAt': '2026-09-03T12:00:00.000Z'},
    {'name': '☕️ Coffee Tip', 'amountCents': 289, 'createdAt': '2026-09-02T12:00:00.000Z'},
  ],
};

void main() {
  late FakeBackend backend;
  late BuildContext hostContext;

  setUp(() => SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true}));
  tearDown(CommunityPackage.reset);

  Future<void> start(
    WidgetTester tester, {
    ThemeData? theme,
    String locale = 'en',
    Size size = const Size(390, 844),
    bool admin = false,
  }) async {
    backend = FakeBackend();
    const config = CommunityConfig(
      backendUrl: 'https://example.com',
      appId: 'inventory',
      paymentLinkUrl: 'https://buy.stripe.com/test_example',
    );
    await CommunityPackage.init(config);
    CommunityDependencies.register(
      config,
      adminTokenStore: MemoryAdminTokenStore(admin ? 'tok' : null),
      httpClient: backend.client,
      anonIdSource: FakeAnonIdSource(id: _id),
    );
    await pumpLocalized(
      tester,
      Builder(
        builder: (c) {
          hostContext = c;
          return const Scaffold();
        },
      ),
      theme: theme,
      locale: locale,
      size: size,
    );
    unawaited(CommunityPackage.openCommunity(hostContext));
    await tester.pumpAndSettle();
    backend.answerAt('GET', '/v1/costs', _costs());
    backend.answerAt('GET', '/v1/tips', _tips());
    final l = CommunityLocalizations.forLocale(Locale(locale));
    await tester.tap(find.text(sentenceCase(l.costsTips)));
    await tester.pumpAndSettle();
  }

  Future<void> openTips(WidgetTester tester, String locale) async {
    await tester.tap(find.text(CommunityLocalizations.forLocale(Locale(locale)).tipsTab));
    await tester.pumpAndSettle();
  }

  testWidgets('the screen has the refreshed look: header, cards 16 from the sides, 12 apart', (tester) async {
    await start(tester);
    final screen = find.byType(CostsTipsScreen);
    expect(tester.getSize(find.descendant(of: screen, matching: find.byType(AppBar))).height, 56);
    final cards = find.byType(FeedbackCard);
    expect(tester.getRect(cards.first).left, 16);
    expect(tester.getRect(cards.at(1)).top - tester.getRect(cards.first).bottom, 12);
  });

  testWidgets('the Tip button: a round tonal 48 button with a line coffee icon, like My History', (tester) async {
    await start(tester);
    final button = find.byType(TipButton);
    final iconButton = find.descendant(of: button, matching: find.byType(RefreshIconButton));
    expect(tester.widget<RefreshIconButton>(iconButton).tonal, isTrue);
    expect(find.descendant(of: button, matching: find.byIcon(Icons.coffee_outlined)), findsOneWidget);
    expect(tester.getSize(find.descendant(of: button, matching: find.byType(InkWell)).first), const Size(48, 48));
    expect(tester.getRect(button).right, 390 - 8);
    // No emoji and no gold edge.
    expect(find.descendant(of: button, matching: find.text('🧧')), findsNothing);
    final shape = tester.widget<Material>(find.descendant(of: button, matching: find.byType(Material)).first).shape;
    expect(shape is OutlinedBorder ? shape.side : BorderSide.none, BorderSide.none);
  });

  testWidgets('the switch: 48 high, radius 12; the selected half has a tonal primary fill, no edge', (tester) async {
    await start(tester);
    final toggle = find.byType(CostsTipsSwitch);
    expect(tester.getSize(toggle), const Size(252, 48));
    Material half(String label) =>
        tester.widget<Material>(find.ancestor(of: find.text(label), matching: find.byType(Material)).first);
    final context = tester.element(toggle);
    expect(half('Costs').color, CostsTipsSwitch.selectedFill(context));
    expect(half('Tips').color, Colors.transparent);
    expect(half('Costs').shape, isNull);
    await openTips(tester, 'en');
    expect(half('Tips').color, CostsTipsSwitch.selectedFill(context));
    expect(half('Costs').color, Colors.transparent);
  });

  // Johannes, M2 test: cost and tip cards look like the feedback cards.
  testWidgets('Tips: group headers 48 with a rounded chevron; tips are cards like the feedback cards', (tester) async {
    await start(tester);
    await openTips(tester, 'en');
    final header = find.byType(AmountGroupHeader);
    expect(tester.getSize(header.first).height, 48);
    expect(find.byIcon(Icons.expand_more_rounded), findsNWidgets(2));
    final row = find.byType(TipRow);
    final material = tester.widget<Material>(find.descendant(of: row.first, matching: find.byType(Material)).first);
    expect((material.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(16));
    expect(tester.getRect(row.at(1)).top - tester.getRect(row.first).bottom, 12);
    // Johannes, round 3: no 🧧 on the card; the name (with its own emoji)
    // and the age share a 48 high top line, 16 in; the amount below it in
    // the cost size, 16 from the bottom.
    expect(find.descendant(of: row, matching: find.text('🧧')), findsNothing);
    final short = row.at(1);
    final card = tester.getRect(short);
    final name = find.descendant(
      of: short,
      matching: find.byWidgetPredicate((w) => w is Text && w.style?.fontSize == RefreshTokens.bodySize),
    );
    expect(name, findsOneWidget);
    final age = tester.getRect(find.descendant(of: short, matching: find.textContaining('ago')));
    expect(tester.getRect(name).center.dy - card.top, closeTo(24, 0.5));
    expect(age.center.dy, closeTo(tester.getRect(name).center.dy, 1));
    expect(tester.getRect(name).left - card.left, 16);
    expect(card.right - age.right, 16);
    final amountFinder = find.descendant(of: short, matching: find.textContaining('\$'));
    expect(tester.widget<Text>(amountFinder).style?.fontSize, RefreshTokens.countTextSize);
    expect(tester.getRect(amountFinder).top - card.top, 48);
    expect(card.bottom - tester.getRect(amountFinder).bottom, 16);
    // A name on several lines: the age stays beside its first line.
    final longName = tester.getRect(find.descendant(of: row.first, matching: find.textContaining('A very long')));
    final longAge = tester.getRect(find.descendant(of: row.first, matching: find.textContaining('ago')));
    expect(longName.height, greaterThan(age.height * 1.5));
    expect(longAge.top, closeTo(longName.top, 4));
    expect(longName.top - tester.getRect(row.first).top, 12);
  });

  for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
    for (final code in communityLanguages) {
      testWidgets('$name, $code at 320 px: both tabs fit; text reads at 4.5:1', (tester) async {
        await start(tester, theme: theme, locale: code, size: const Size(320, 568));
        expect(tester.takeException(), isNull);
        final l = CommunityLocalizations.forLocale(Locale(code));
        final background = theme.scaffoldBackgroundColor;

        // Total row and switch labels.
        expect(RefreshColors.contrast(textColor(tester, find.text(l.total)), background), greaterThanOrEqualTo(4.5));
        final track = RefreshColors.field(tester.element(find.byType(CostsTipsSwitch)));
        final selected = CostsTipsSwitch.selectedFill(tester.element(find.byType(CostsTipsSwitch)));
        expect(RefreshColors.contrast(textColor(tester, find.text(l.costsTab)), selected), greaterThanOrEqualTo(4.5));
        expect(RefreshColors.contrast(textColor(tester, find.text(l.tipsTab)), track), greaterThanOrEqualTo(4.5));

        await openTips(tester, code);
        expect(tester.takeException(), isNull);
        expect(find.byType(TipRow), findsNWidgets(2));
        final rowFinder = find.byType(TipRow).first;
        final card = RefreshColors.card(tester.element(rowFinder));
        for (final text in tester.widgetList<Text>(find.descendant(of: rowFinder, matching: find.byType(Text)))) {
          expect(RefreshColors.contrast(text.style!.color!, card), greaterThanOrEqualTo(4.5), reason: text.data);
        }
        final headerFinder = find.byType(AmountGroupHeader).first;
        for (final text in tester.widgetList<Text>(find.descendant(of: headerFinder, matching: find.byType(Text)))) {
          expect(RefreshColors.contrast(text.style!.color!, background), greaterThanOrEqualTo(4.5), reason: text.data);
        }
      });
    }
  }

  testWidgets('admin: the + next to Total is a round 48 line icon, 8 from the right edge', (tester) async {
    await start(tester, admin: true);
    final add = find.byIcon(Icons.add_rounded);
    expect(add, findsOneWidget);
    final button = find.ancestor(of: add, matching: find.byType(RefreshIconButton));
    expect(tester.getSize(find.ancestor(of: add, matching: find.byType(InkWell)).first), const Size(48, 48));
    expect(tester.getRect(button).right, 390 - 8);
    expect(tester.widget<Icon>(add).size ?? tester.widget<RefreshIconButton>(button).iconSize, 26);
    final background = Theme.of(tester.element(add)).scaffoldBackgroundColor;
    expect(RefreshColors.contrast(tester.widget<RefreshIconButton>(button).color!, background), greaterThanOrEqualTo(4.5));
  });

  for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
    for (final code in communityLanguages) {
      testWidgets('$name, $code at 320 px: Add Cost, the emoji picker and Add Tip fit; amounts read at 4.5:1', (tester) async {
        await start(tester, theme: theme, locale: code, size: const Size(320, 568), admin: true);
        final l = CommunityLocalizations.forLocale(Locale(code));
        backend.answerAt('GET', '/v1/admin/cost-categories', {
          'items': [
            {'id': 1, 'emoji': '🔄', 'name': 'Maintenance'},
          ],
        });
        await tester.tap(find.byTooltip(l.addCost));
        await tester.pumpAndSettle();
        expect(find.byType(AddCostSheet), findsOneWidget);
        await tester.enterText(find.widgetWithText(TextField, l.cost).first, '12');
        await tester.pump();
        final amount = tester.widget<TextField>(find.widgetWithText(TextField, l.cost).first);
        final fill = RefreshColors.field(tester.element(find.byType(AddCostSheet)));
        expect(RefreshColors.contrast(amount.style!.color!, fill), greaterThanOrEqualTo(4.5));
        await tester.ensureVisible(find.text(sentenceCase(l.save)));
        await tester.tap(find.text(sentenceCase(l.save)));
        await tester.pumpAndSettle();
        expect(find.text(l.enterDescription), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text(sentenceCase(l.cancel)));
        await tester.tap(find.text(sentenceCase(l.cancel)));
        await tester.pumpAndSettle();

        await openTips(tester, code);
        await tester.tap(find.byTooltip(l.addTip));
        await tester.pumpAndSettle();
        // The full emoji picker, its title and search in the language.
        await tester.tap(find.byType(EmojiBox));
        await tester.pumpAndSettle();
        expect(find.text(sentenceCase(l.chooseEmoji)), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();
        expect(find.text(l.emojiSearchHint), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byType(EmojiPickerSheet), findsNothing);
        await tester.tap(find.byType(EmojiBox));
        await tester.pumpAndSettle();
        await tester.tap(find.text('🙂'));
        await tester.pumpAndSettle();
        expect(find.descendant(of: find.byType(EmojiBox), matching: find.text('🙂')), findsOneWidget);
        await tester.enterText(find.widgetWithText(TextField, l.tipAmount).first, '5');
        await tester.pump();
        final tip = tester.widget<TextField>(find.widgetWithText(TextField, l.tipAmount).first);
        expect(RefreshColors.contrast(tip.style!.color!, fill), greaterThanOrEqualTo(4.5));
        await tester.ensureVisible(find.text(sentenceCase(l.save)));
        await tester.tap(find.text(sentenceCase(l.save)));
        await tester.pumpAndSettle();
        expect(find.text(l.enterTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('Date box', () {
    const expected = {
      'en': 'Nov 23, 2026',
      'de': '23. Nov. 2026',
      'es': '23 nov 2026',
      'fr': '23 nov. 2026',
      'pt': '23 de nov. de 2026',
    };
    for (final MapEntry(key: code, value: text) in expected.entries) {
      testWidgets('$code: the month as a word, on one line at 320 px', (tester) async {
        await pumpLocalized(
          tester,
          Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: DateBox(day: DateTime(2026, 11, 23), onChanged: (_) {}, today: DateTime(2026, 11, 23)),
            ),
          ),
          locale: code,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull);
        final date = find.text(text);
        expect(date, findsOneWidget);
        // One line: as high as a single line of its style.
        final style = tester.widget<Text>(date).style!;
        expect(tester.getSize(date).height, lessThanOrEqualTo(style.fontSize! * (style.height ?? 1.5) + 1));
      });
    }
  });
}
