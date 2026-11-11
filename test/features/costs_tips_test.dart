import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/data/models/costs_tips.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/costs_tips/presentation/costs_tips_controller.dart';
import 'package:community_package/src/features/costs_tips/presentation/costs_tips_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _id = '0b5e7c2a-1111-4222-8333-444455556666';
const _link = 'https://buy.stripe.com/test_example';
const _channel = MethodChannel('plugins.flutter.io/url_launcher');

Map<String, dynamic> costsJson(Map<int, int> costs) => {
  'totalCents': costs.values.fold(0, (a, b) => a + b),
  'items': [for (final e in costs.entries) feedbackJson(e.key, costCents: e.value, status: 'done')],
};

Map<String, dynamic> tip(String name, int cents, DateTime at) => {
  'name': name,
  'amountCents': cents,
  'createdAt': at.toUtc().toIso8601String(),
};

Map<String, dynamic> tipsJson(List<Map<String, dynamic>> items) => {
  'totalCents': items.fold<int>(0, (a, t) => a + (t['amountCents'] as int)),
  'items': items,
};

void main() {
  late FakeBackend backend;
  late BuildContext hostContext;
  late List<String> launched;

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    launched = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'launch') launched.add((call.arguments as Map)['url'] as String);
      return true;
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    CommunityPackage.reset();
  });

  Future<void> start(
    WidgetTester tester, {
    String? link = _link,
    Locale locale = const Locale('en'),
    bool dark = true,
  }) async {
    backend = FakeBackend();
    final config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory', paymentLinkUrl: link);
    await CommunityPackage.init(config);
    CommunityDependencies.register(
      config,
      adminTokenStore: MemoryAdminTokenStore(),
      httpClient: backend.client,
      anonIdSource: FakeAnonIdSource(id: _id),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('de'), Locale('es'), Locale('fr'), Locale('pt')],
        localizationsDelegates: const [
          CommunityLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (c) {
            hostContext = c;
            return const Scaffold();
          },
        ),
      ),
    );
    unawaited(CommunityPackage.openCommunity(hostContext));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    Map<String, dynamic>? costs,
    Map<String, dynamic>? tips,
    String row = 'Costs & Tips',
  }) async {
    backend.answerAt('GET', '/v1/costs', costs ?? costsJson({}));
    backend.answerAt('GET', '/v1/tips', tips ?? tipsJson([]));
    await tap(tester, find.text(row));
  }

  group('Community App rows', () {
    testWidgets('Costs & Tips and give a Tip follow follow the Progress; give a Tip opens the link', (tester) async {
      await start(tester);
      final labels = ['all Feedback', 'follow the Progress', 'Costs & Tips', 'give a Tip'];
      final ys = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
      expect(ys, [...ys]..sort());
      expect(find.text('🤑'), findsOneWidget);
      expect(find.text('🧧'), findsOneWidget);

      await tap(tester, find.text('give a Tip'));
      expect(launched, [_link]);
    });

    testWidgets('without a Payment Link there is no give a Tip row', (tester) async {
      await start(tester, link: null);
      expect(find.text('Costs & Tips'), findsOneWidget);
      expect(find.text('give a Tip'), findsNothing);
    });
  });

  testWidgets('Costs tab: the total in red and the feedback with a cost; a card opens its detail', (tester) async {
    await start(tester);
    await open(tester, costs: costsJson({2: 5000, 7: 30}));

    expect(find.text('Costs & Tips'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('50.30 \$'), findsOneWidget);
    expect(find.byType(FeedbackCard), findsNWidgets(2));
    expect(backend.requests.any((r) => r.url.path == '/v1/tips'), isTrue);

    backend.answerAt('GET', '/v1/feedback/2', feedbackJson(2, costCents: 5000, status: 'done'));
    backend.answerAt('GET', '/v1/feedback/2/comments', {'items': <Object>[]});
    await tap(tester, find.text('Feedback 2'));
    expect(find.text('Feedback 2'), findsWidgets);
    expect(find.text('Total'), findsNothing);
  });

  testWidgets('Tips tab: years and months with totals, tips with name, age and amount; both collapse', (tester) async {
    await start(tester);
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, 1, 12);
    // Last year, in a month other than this one, so the names differ.
    final otherMonth = now.month == 6 ? 7 : 6;
    final lastYear = DateTime(now.year - 1, otherMonth, 5, 12);
    final otherName = CommunityLocalizations.forLocale(const Locale('en')).monthNames[otherMonth - 1];
    await open(
      tester,
      tips: tipsJson([
        tip('☕️ Coffee Tip', 289, thisMonth),
        tip('☕️ Coffee Tip', 1000, thisMonth.subtract(const Duration(hours: 1))),
        tip('🍺 Beer Tip', 500, lastYear),
      ]),
    );
    await tap(tester, find.text('Tips'));

    expect(find.text('17.89 \$'), findsOneWidget); // total
    expect(find.text('${now.year}'), findsOneWidget);
    expect(find.text('${now.year - 1}'), findsOneWidget);
    final monthName = CommunityLocalizations.forLocale(const Locale('en')).monthNames[now.month - 1];
    expect(find.text(monthName), findsOneWidget);
    expect(find.text(otherName), findsOneWidget);
    expect(find.text('12.89 \$'), findsNWidgets(2)); // this year and this month
    expect(find.byType(TipRow), findsNWidgets(3));
    expect(find.text('2.89 \$'), findsOneWidget);
    expect(find.text('🍺 Beer Tip'), findsOneWidget);

    // Settings-21: totals end 18 from the right edge, tip amounts 21.5;
    // months sit indented under their year.
    final width = tester.getSize(find.byType(CostsTipsScreen)).width;
    final totals = find.text('12.89 \$');
    expect(tester.getTopRight(totals.at(0)).dx, closeTo(width - 18, 0.5));
    expect(tester.getTopRight(totals.at(1)).dx, closeTo(width - 18, 0.5));
    expect(tester.getTopRight(find.text('2.89 \$')).dx, closeTo(width - 21, 0.5));
    expect(tester.getTopLeft(find.text('${now.year}')).dx, closeTo(16, 0.5));
    expect(tester.getTopLeft(find.text(monthName)).dx, closeTo(16 + TipGroupHeader.nestedIndent, 0.5));

    // A month collapses its tips; the year collapses its months.
    await tap(tester, find.text(otherName));
    expect(find.text('🍺 Beer Tip'), findsNothing);
    expect(find.text(otherName), findsOneWidget);
    await tap(tester, find.text('${now.year}'));
    expect(find.text(monthName), findsNothing);
    expect(find.byType(TipRow), findsNothing);
    await tap(tester, find.text('${now.year}'));
    expect(find.byType(TipRow), findsNWidgets(2));
  });

  testWidgets('the 🧧 header button opens the Payment Link; without one it is gone', (tester) async {
    await start(tester);
    await open(tester);
    await tap(tester, find.byTooltip('Give a Tip'));
    expect(launched, [_link]);
  });

  group('pull-to-refresh on Tips', () {
    Future<void> pull(WidgetTester tester, Map<String, dynamic> answer) async {
      backend.answerAt('GET', '/v1/tips', answer);
      await tester.fling(find.byType(ListView).last, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
    }

    final tips = tipsJson([tip('☕️ Coffee Tip', 100, DateTime(2026, 11, 1))]);

    testWidgets('asks the backend to read Stripe now; a new tip shows, no message', (tester) async {
      await start(tester);
      await open(tester, tips: tips);
      await tap(tester, find.text('Tips'));
      await pull(tester, {
        ...tipsJson([tip('☕️ Coffee Tip', 100, DateTime(2026, 11, 1)), tip('🍺 Beer Tip', 500, DateTime(2026, 11, 2))]),
        'refresh': 'done',
      });
      expect(backend.requests.last.url.queryParameters['refresh'], '1');
      expect(find.text('🍺 Beer Tip'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('within a minute of the last check it says so', (tester) async {
      await start(tester);
      await open(tester, tips: tips);
      await tap(tester, find.text('Tips'));
      await pull(tester, {...tips, 'refresh': 'too_soon'});
      expect(find.text('Tips were just checked. Pull down again in a minute to look for new ones.'), findsOneWidget);
    });

    testWidgets('when Stripe fails it says so and keeps the tips', (tester) async {
      await start(tester);
      await open(tester, tips: tips);
      await tap(tester, find.text('Tips'));
      await pull(tester, {...tips, 'refresh': 'failed'});
      expect(find.text("Couldn't check for new tips right now. Please try again later."), findsOneWidget);
      expect(find.byType(TipRow), findsOneWidget);
    });
  });

  testWidgets('back from the Payment Link, the Tips tab shows and checks for the new tip', (tester) async {
    await start(tester);
    await open(tester);
    await tap(tester, find.byTooltip('Give a Tip'));
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    backend.answerAt('GET', '/v1/tips', {
      ...tipsJson([tip('☕️ Coffee Tip', 300, DateTime.now())]),
      'refresh': 'done',
    });
    for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    final lastTips = backend.requests.lastWhere((r) => r.url.path == '/v1/tips');
    expect(lastTips.url.queryParameters['refresh'], '1');
    expect(find.byType(TipRow), findsOneWidget);
    expect(find.text('3 \$'), findsWidgets);
  });

  testWidgets('no 🧧 header button without a Payment Link', (tester) async {
    await start(tester, link: null);
    await open(tester);
    expect(find.byType(TipButton), findsNothing);
  });

  testWidgets('empty tabs say so, with a zero total', (tester) async {
    await start(tester);
    await open(tester);
    expect(find.text('No costs yet'), findsOneWidget);
    expect(find.text('0 \$'), findsOneWidget);
    await tap(tester, find.text('Tips'));
    expect(find.text('No tips yet'), findsOneWidget);
  });

  testWidgets('a failed first load shows the error with a retry', (tester) async {
    await start(tester);
    backend.offlineAt('GET', '/v1/costs');
    backend.answerAt('GET', '/v1/tips', tipsJson([]));
    await tap(tester, find.text('Costs & Tips'));
    expect(find.text('Try again'), findsOneWidget);

    backend.answerAt('GET', '/v1/costs', costsJson({3: 100}));
    await tap(tester, find.text('Try again'));
    expect(find.byType(FeedbackCard), findsOneWidget);
  });

  test('tips group by local year and month, newest first', () {
    final years = CostsTipsController.groupTips([
      Tip(name: 'a', amountCents: 100, createdAt: DateTime(2026, 3, 2, 12)),
      Tip(name: 'b', amountCents: 200, createdAt: DateTime(2025, 12, 31, 12)),
      Tip(name: 'c', amountCents: 300, createdAt: DateTime(2026, 3, 9, 12)),
      Tip(name: 'd', amountCents: 400, createdAt: DateTime(2026, 1, 9, 12)),
    ]);
    expect(years.map((y) => (y.year, y.totalCents)), [(2026, 800), (2025, 200)]);
    expect(years.first.months.map((m) => (m.month, m.totalCents)), [(3, 400), (1, 400)]);
    expect(years.first.months.first.tips.map((t) => t.name), ['c', 'a']);
  });

  group('5 languages at 320 px, light and dark', () {
    for (final code in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final dark in [false, true]) {
        testWidgets('$code ${dark ? 'dark' : 'light'}: rows, both tabs and the empty states fit', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final l = CommunityLocalizations.forLocale(Locale(code));
          await start(tester, locale: Locale(code), dark: dark);
          expect(find.text(l.giveTip), findsOneWidget);

          await open(
            tester,
            row: l.costsTips,
            costs: costsJson({2: 1234567, 3: 50}),
            tips: tipsJson([
              tip('☕️ A very long coffee tip name for testing', 99999, DateTime(2026, 9, 3)),
            ]),
          );
          expect(find.byType(FeedbackCard), findsNWidgets(2));
          expect(tester.takeException(), isNull);
          await tap(tester, find.text(l.tipsTab));
          expect(find.byType(TipRow), findsOneWidget);
          expect(find.text(l.monthNames[8]), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tap(tester, find.byTooltip(l.back).last);
          await open(tester, row: l.costsTips);
          expect(find.text(l.emptyCostsTitle), findsOneWidget);
          await tap(tester, find.text(l.tipsTab));
          expect(find.text(l.emptyTipsTitle), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
