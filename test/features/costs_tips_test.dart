import 'dart:convert';
import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/utils/formatters.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/core/widgets/feedback_card_skeleton.dart';
import 'package:community_package/src/core/widgets/scroll_to_top.dart';
import 'package:community_package/src/data/models/costs_tips.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/costs_tips/presentation/add_cost_tip_sheets.dart';
import 'package:community_package/src/features/costs_tips/presentation/costs_tips_controller.dart';
import 'package:community_package/src/features/costs_tips/presentation/costs_tips_screen.dart';
import 'package:community_package/src/features/costs_tips/presentation/emoji_picker_sheet.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:community_package/src/core/theme/community_tokens.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

Map<String, dynamic> manualCost(int id, String date, String description, int cents, {String emoji = '🔄'}) => {
  'id': id,
  'date': date,
  'description': description,
  'amountCents': cents,
  'category': {'id': 1, 'emoji': emoji, 'name': 'Maintenance'},
};

Map<String, dynamic> manualTip(int id, String date, String emoji, String title, int cents) => {
  'id': id,
  'manual': true,
  'name': '$emoji $title',
  'emoji': emoji,
  'title': title,
  'date': date,
  'amountCents': cents,
  'createdAt': '${date}T12:00:00.000Z',
};

const _categories = {
  'items': [
    {'id': 1, 'emoji': '🔄', 'name': 'Maintenance'},
  ],
};

String _today() => formatDay(DateTime.now());

/// [amount] as the tab's Total, not a year's or a month's.
Finder _total(String amount, {String label = 'Total'}) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
  matching: find.text(amount),
);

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
    bool admin = false,
  }) async {
    backend = FakeBackend();
    final config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory', paymentLinkUrl: link);
    await CommunityPackage.init(config);
    CommunityDependencies.register(
      config,
      adminTokenStore: MemoryAdminTokenStore(admin ? 'tok' : null),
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
    await tap(tester, find.text(sentenceCase(row)));
  }

  // Asad, round 4 check: the skeleton started far below the tabs, with
  // empty room where the headers come. It now draws the year and month
  // headers too, and its first row sits where the first real row lands.
  testWidgets('while loading, both tabs show header and row placeholders where the list will be', (tester) async {
    await start(tester);
    final costs = Completer<void>();
    final tips = Completer<void>();
    backend.answerAtLater('GET', '/v1/costs', costs.future, costsJson({2: 5000}));
    backend.answerAtLater('GET', '/v1/tips', tips.future, tipsJson([tip('☕️ Coffee Tip', 289, DateTime.now())]));
    await tester.tap(find.text('Costs & Tips'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final costRow = find.byType(FeedbackCardSkeleton);
    expect(costRow, findsNWidgets(3));
    final costSkeletonTop = tester.getTopLeft(costRow.first).dy;

    await tester.tap(find.text('Tips'));
    await tester.pump(const Duration(milliseconds: 600));
    final tipRow = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_TipRowSkeleton');
    expect(tipRow, findsNWidgets(3));
    final tipSkeletonTop = tester.getTopLeft(tipRow.first).dy;
    // Two header placeholders above the rows, on each tab.
    expect(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_HeaderSkeleton'), findsNWidgets(2));

    tips.complete();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(TipRow).first).dy, closeTo(tipSkeletonTop, 0.5));

    await tester.tap(find.text('Costs'));
    costs.complete();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(FeedbackCard).first).dy, closeTo(costSkeletonTop, 0.5));
  });

  group('Community App rows', () {
    testWidgets('Costs & Tips and give a Tip follow follow the Progress; give a Tip opens the link', (tester) async {
      await start(tester);
      final labels = ['Feedback', 'Progress', 'Costs & Tips', 'Give a Tip'];
      final ys = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
      expect(ys, [...ys]..sort());
      expect(find.text('🤑'), findsOneWidget);
      expect(find.text('🧧'), findsOneWidget);

      await tap(tester, find.text('Give a Tip'));
      expect(launched, [_link]);
    });

    testWidgets('without a Payment Link there is no give a Tip row', (tester) async {
      await start(tester, link: null);
      expect(find.text('Costs & Tips'), findsOneWidget);
      expect(find.text('Give a Tip'), findsNothing);
    });
  });

  testWidgets('Costs tab: the total in red and the feedback with a cost; a card opens its detail', (tester) async {
    await start(tester);
    await open(tester, costs: costsJson({2: 5000, 7: 30}));

    expect(find.text('Costs & Tips'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(_total('50.30 \$'), findsOneWidget);
    expect(find.byType(FeedbackCard), findsNWidgets(2));
    expect(backend.requests.any((r) => r.url.path == '/v1/tips'), isTrue);
    expect(find.ancestor(of: find.byType(FeedbackCard).first, matching: find.byType(ScrollToTop)), findsOneWidget);

    backend.answerAt('GET', '/v1/feedback/2', feedbackJson(2, costCents: 5000, status: 'done'));
    backend.answerAt('GET', '/v1/feedback/2/comments', {'items': <Object>[]});
    await tap(tester, find.text('Feedback 2'));
    expect(find.text('Feedback 2'), findsWidgets);
    expect(find.text('Total'), findsNothing);
  });

  testWidgets('Tips tab: years and months with totals, tips with name, age and amount; both collapse', (tester) async {
    await start(tester);
    // Room for all three tip cards.
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
        tip('🍰 Cake Tip', 500, lastYear),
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
    expect(find.text('🍰 Cake Tip'), findsOneWidget);

    // Refreshed look: header labels start and totals end at the cards'
    // edges, 16 from the screen's sides (Asad's check, 14 Dec); a tip
    // card's name and amount start 32 in (16 screen + 16 card padding);
    // months start where their year starts.
    final width = tester.getSize(find.byType(CostsTipsScreen)).width;
    final totals = find.text('12.89 \$');
    final card = tester.getRect(find.byType(TipRow).first);
    expect(card.left, 16);
    expect(card.right, width - 16);
    expect(tester.getTopRight(totals.at(0)).dx, closeTo(card.right, 0.5));
    expect(tester.getTopRight(totals.at(1)).dx, closeTo(card.right, 0.5));
    expect(tester.getTopLeft(find.text('${now.year}')).dx, closeTo(card.left, 0.5));
    expect(tester.getTopLeft(find.text(monthName)).dx, closeTo(card.left, 0.5));
    expect(tester.getTopLeft(find.text('2.89 \$')).dx, closeTo(32, 0.5));
    expect(tester.getTopLeft(find.text('🍰 Cake Tip')).dx, closeTo(32, 0.5));

    // A month collapses its tips; the year collapses its months.
    await tap(tester, find.text(otherName));
    expect(find.text('🍰 Cake Tip'), findsNothing);
    expect(find.text(otherName), findsOneWidget);

    // Johannes, round 3: a month header is spaced like a year header.
    // Both are 48 high and follow a tip card 12 below it.
    final headers = find.byType(AmountGroupHeader);
    final rects = [for (var i = 0; i < 4; i++) tester.getRect(headers.at(i))];
    expect([for (final r in rects) r.height], [48, 48, 48, 48]);
    expect(rects[1].top, rects[0].bottom, reason: 'month right under its year');
    expect(rects[3].top, rects[2].bottom, reason: 'collapsed month right under its year');
    final lastThisYear = tester.getRect(find.byType(TipRow).last);
    expect(rects[2].top - lastThisYear.bottom, 12, reason: 'year after a tip card');
    final firstTip = tester.getRect(find.byType(TipRow).first);
    expect(tester.getRect(find.byType(TipRow).at(1)).top - firstTip.bottom, 12);
    await tap(tester, find.text('${now.year}'));
    expect(find.text(monthName), findsNothing);
    expect(find.byType(TipRow), findsNothing);
    await tap(tester, find.text('${now.year}'));
    expect(find.byType(TipRow), findsNWidgets(2));
  });

  // Johannes, round 3: the year's header stays at the top while its year
  // scrolls under it, and the next year's header pushes it away.
  testWidgets('Tips: the year header stays pinned, and the next year pushes it away', (tester) async {
    await start(tester);
    final now = DateTime.now();
    await open(
      tester,
      tips: tipsJson([
        for (var i = 0; i < 12; i++) tip('☕️ Coffee Tip $i', 100, DateTime(now.year, now.month, 1, 12).subtract(Duration(hours: i))),
        for (var i = 0; i < 12; i++) tip('🍰 Cake Tip $i', 100, DateTime(now.year - 1, 6, 5, 12).subtract(Duration(hours: i))),
      ]),
    );
    await tap(tester, find.text('Tips'));
    final list = find.byType(CustomScrollView);
    final top = tester.getTopLeft(list).dy;
    final position = tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable))).position;
    Rect header(int year) => tester.getRect(
      find.ancestor(of: find.text('$year'), matching: find.byType(AmountGroupHeader)),
    );

    // Halfway through this year: its header sits at the top, over the tips.
    position.jumpTo(600);
    await tester.pumpAndSettle();
    expect(header(now.year).top, top);
    expect(tester.getRect(find.byType(TipRow).first).top, lessThan(top), reason: 'tips scroll under it');
    final background = tester.widget<Material>(
      find.ancestor(of: find.byType(AmountGroupHeader).first, matching: find.byType(Material)).first,
    );
    expect(background.color, Theme.of(tester.element(list)).scaffoldBackgroundColor);

    // Last year's header arrives and pushes this year's up.
    final lastYear = find.text('${now.year - 1}');
    while (lastYear.evaluate().isEmpty || header(now.year - 1).top > top + 200) {
      position.jumpTo(position.pixels + 100);
      await tester.pumpAndSettle();
    }
    expect(header(now.year).top, top, reason: 'still pinned while its year is on screen');
    final lastYearAt = header(now.year - 1).top;
    position.jumpTo(position.pixels + (lastYearAt - top) - 20);
    await tester.pumpAndSettle();
    expect(header(now.year - 1).top, top + 20);
    expect(header(now.year).bottom, top + 20, reason: 'pushed up by the next header');

    // Past it: last year's header is pinned.
    position.jumpTo(position.pixels + 200);
    await tester.pumpAndSettle();
    expect(header(now.year - 1).top, top);
    expect(find.text('${now.year}'), findsNothing);
  });

  // Johannes, round 3: Costs grouped like Tips. A feedback's cost counts
  // in the month the feedback was posted (no date is kept for the cost);
  // a manual cost in the month of its day.
  testWidgets('Costs tab: years and months with red totals; they collapse apart from Tips', (tester) async {
    await start(tester);
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(
      tester,
      costs: {
        'totalCents': 5000 + 700 + 300,
        'items': [
          feedbackJson(2, costCents: 5000, status: 'done'), // 3 Nov 2026
          {...feedbackJson(4, costCents: 300, status: 'done'), 'createdAt': '2025-06-10T10:00:00.000Z'},
        ],
        'manual': [manualCost(5, '2026-10-01', 'Server', 700)],
      },
      tips: tipsJson([tip('☕️ Coffee Tip', 100, DateTime(2026, 11, 2, 12))]),
    );

    final header = find.byType(AmountGroupHeader);
    String label(int i) => tester.widgetList<Text>(find.descendant(of: header.at(i), matching: find.byType(Text))).first.data!;
    String amount(int i) => tester.widgetList<Text>(find.descendant(of: header.at(i), matching: find.byType(Text))).last.data!;
    expect([for (var i = 0; i < 5; i++) (label(i), amount(i))], [
      ('2026', '57 \$'),
      ('November', '50 \$'),
      ('October', '7 \$'),
      ('2025', '3 \$'),
      ('June', '3 \$'),
    ]);
    // Each row under its month: #2 in November, Server in October.
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(top(find.text('Feedback 2')), inExclusiveRange(top(find.text('November')), top(find.text('October'))));
    expect(top(find.text('Server')), inExclusiveRange(top(find.text('October')), top(find.text('2025'))));
    expect(top(find.text('Feedback 4')), greaterThan(top(find.text('June'))));

    // Headers line up with the cards' edges, 16 from the screen's sides.
    final yearHeader = tester.getRect(header.first);
    expect(yearHeader.left, 16);
    expect(yearHeader.right, 390 - 16);
    expect(tester.getTopLeft(find.text('2026')).dx, closeTo(16, 0.5));
    expect(tester.getTopRight(find.text('57 \$')).dx, closeTo(390 - 16, 0.5));

    // Totals in the costs' red, at 4.5:1, like the Total.
    final context = tester.element(header.first);
    final background = Theme.of(context).scaffoldBackgroundColor;
    final red = tester.widget<Text>(find.descendant(of: header.first, matching: find.text('57 \$'))).style!.color!;
    expect(red, RefreshColors.readable(CommunityColors.of(context).cost, Theme.of(context).colorScheme.onSurface, background, 4.5));
    expect(RefreshColors.contrast(red, background), greaterThanOrEqualTo(4.5));

    // A month and a year collapse.
    await tap(tester, find.text('October'));
    expect(find.text('Server'), findsNothing);
    await tap(tester, find.text('2026'));
    expect(find.text('November'), findsNothing);
    expect(find.text('Feedback 2'), findsNothing);
    expect(find.text('Feedback 4'), findsOneWidget);

    // Tips keep their own: 2026 is still open there.
    await tap(tester, find.text('Tips'));
    expect(find.text('☕️ Coffee Tip'), findsOneWidget);
    await tap(tester, find.text('Costs'));
    expect(find.text('Feedback 2'), findsNothing);
  });

  testWidgets('the Tip header button opens the Payment Link; without one it is gone', (tester) async {
    await start(tester);
    await open(tester);
    await tap(tester, find.byTooltip('Give a Tip'));
    expect(launched, [_link]);
  });

  group('pull-to-refresh on Tips', () {
    Future<void> pull(WidgetTester tester, Map<String, dynamic> answer) async {
      backend.answerAt('GET', '/v1/tips', answer);
      await tester.fling(find.byType(CustomScrollView).last, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
    }

    final tips = tipsJson([tip('☕️ Coffee Tip', 100, DateTime(2026, 11, 1))]);

    testWidgets('asks the backend to read Stripe now; a new tip shows, no message', (tester) async {
      await start(tester);
      await open(tester, tips: tips);
      await tap(tester, find.text('Tips'));
      await pull(tester, {
        ...tipsJson([tip('☕️ Coffee Tip', 100, DateTime(2026, 11, 1)), tip('🍰 Cake Tip', 500, DateTime(2026, 11, 2))]),
        'refresh': 'done',
      });
      expect(backend.requests.last.url.queryParameters['refresh'], '1');
      expect(find.text('🍰 Cake Tip'), findsOneWidget);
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

  testWidgets('no Tip header button without a Payment Link', (tester) async {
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

  group('admin: manual costs and tips', () {
    testWidgets('not signed in: no +, and a manual row does nothing when tapped', (tester) async {
      await start(tester);
      await open(
        tester,
        costs: {
          'totalCents': 700,
          'items': <Object>[],
          'manual': [manualCost(5, '2026-11-01', 'Server', 700)],
        },
      );
      expect(find.byTooltip('add Cost'), findsNothing);
      expect(find.text('Server'), findsOneWidget);
      await tap(tester, find.text('Server'));
      expect(find.text('Delete this cost?'), findsNothing);
    });

    testWidgets('not signed in: a manual tip shows with its day age and does nothing when tapped', (tester) async {
      await start(tester);
      await open(tester, tips: tipsJson([manualTip(3, _today(), '🍕', 'Pizza', 2000)]));
      await tap(tester, find.text('Tips'));
      expect(find.byTooltip('add Tip'), findsNothing);
      expect(find.text('today'), findsOneWidget);
      await tap(tester, find.text('🍕 Pizza'));
      expect(find.text('Delete this tip?'), findsNothing);
    });

    testWidgets('manual costs mix with the feedback by date, in red, and count in the total', (tester) async {
      await start(tester, admin: true);
      // Room for all four rows under the year and month headers.
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final costs = costsJson({2: 5000, 7: 30}); // 3 Nov and 8 Nov
      await open(
        tester,
        costs: {
          ...costs,
          'totalCents': 5030 + 700 + 100,
          'manual': [manualCost(6, '2026-11-05', 'Domain', 100), manualCost(5, '2026-11-01', 'Server', 700)],
        },
      );
      expect(_total('58.30 \$'), findsOneWidget);
      final ys = [
        for (final f in [
          find.text('Feedback 7'),
          find.text('Domain'),
          find.text('Feedback 2'),
          find.text('Server'),
        ])
          tester.getTopLeft(f).dy,
      ];
      expect(ys, [...ys]..sort());
      // The cost red, raised to 4.5:1 on the card.
      final amount = find.text('💰 7 \$');
      final color = tester.widget<Text>(amount).style!.color!;
      expect(color.r, greaterThan(color.g * 2));
      expect(RefreshColors.contrast(color, RefreshColors.card(tester.element(amount))), greaterThanOrEqualTo(4.5));
    });

    testWidgets('add Cost: today and Maintenance by default, checks the fields, saves, shows the cost', (tester) async {
      await start(tester, admin: true);
      await open(tester, costs: costsJson({2: 5000}));
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));

      expect(find.text('Add Cost'), findsWidgets);
      final now = DateTime.now();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      expect(find.text('${months[now.month - 1]} ${now.day}, ${now.year}'), findsOneWidget);
      expect(find.text('Maintenance'), findsOneWidget);
      // Settings-20: the Cost box starts where the 185 px Category box
      // starts; a longer category name widens only the Category box.
      final sheet = tester.getRect(find.byType(AddCostSheet));
      expect(
        tester.getTopLeft(find.widgetWithText(TextField, 'Cost').first).dx,
        closeTo(sheet.center.dx - AddCostSheet.categoryWidth / 2, 0.5),
      );
      final categoriesRequest = backend.requests.lastWhere((r) => r.url.path == '/v1/admin/cost-categories');
      expect(categoriesRequest.headers['Authorization'], 'Bearer tok');

      await tap(tester, find.text('Save'));
      expect(find.text('Enter a description.'), findsOneWidget);
      expect(find.text('Enter an amount like 50 or 49.99.'), findsOneWidget);
      expect(backend.requests.where((r) => r.url.path == '/v1/admin/costs'), isEmpty);

      await tester.enterText(find.widgetWithText(TextField, 'Description'), '  Apple developer fee ');
      await tester.enterText(find.widgetWithText(TextField, 'Cost'), '99,5');
      backend.answerAt('POST', '/v1/admin/costs', manualCost(9, _today(), 'Apple developer fee', 9950), status: 201);
      backend.answerAt('GET', '/v1/costs', {
        ...costsJson({2: 5000}),
        'totalCents': 14950,
        'manual': [manualCost(9, _today(), 'Apple developer fee', 9950)],
      });
      await tap(tester, find.text('Save'));

      final post = backend.requests.lastWhere((r) => r.url.path == '/v1/admin/costs');
      expect(jsonDecode(post.body), {
        'date': _today(),
        'categoryId': 1,
        'description': 'Apple developer fee',
        'amountCents': 9950,
      });
      expect(post.headers['Authorization'], 'Bearer tok');
      expect(find.byType(AddCostSheet), findsNothing);
      expect(find.text('Apple developer fee'), findsOneWidget);
      expect(find.text('today'), findsOneWidget);
      expect(_total('149.50 \$'), findsOneWidget);
    });

    // Settings-20's 80% scrim; the refreshed sheet: filled fields, the date
    // box filled with radius 12, Cancel and Save 48 high, 12 apart.
    testWidgets('add Cost has the refreshed sheet look', (tester) async {
      await start(tester, admin: true);
      await open(tester, costs: costsJson({2: 5000}));
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));

      expect(tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).last.color, const Color(0xCC000000));
      final sheetFinder = find.byType(AddCostSheet);
      final context = tester.element(sheetFinder);
      final description = tester.widget<TextField>(find.widgetWithText(TextField, 'Description'));
      expect(description.decoration!.filled, isTrue);
      expect(description.decoration!.fillColor, RefreshColors.field(context));
      expect((description.decoration!.enabledBorder! as OutlineInputBorder).borderSide, BorderSide.none);
      final date = find.descendant(of: find.byType(DateBox), matching: find.byType(Material)).first;
      expect(tester.widget<Material>(date).color, RefreshColors.field(context));
      expect(tester.getSize(date).height, greaterThanOrEqualTo(48));
      final cancel = tester.getRect(find.ancestor(of: find.text('Cancel'), matching: find.byType(RefreshButton)));
      final save = tester.getRect(find.ancestor(of: find.text('Save'), matching: find.byType(RefreshButton)));
      expect(cancel.height, 48);
      expect(save.left - cancel.right, 12);
      expect(find.text('Add Cost'), findsOneWidget);
    });

    testWidgets('add Cost: a long category name widens the box instead of being cut', (tester) async {
      await start(tester, admin: true);
      await open(tester);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));

      final name = find.text('Maintenance');
      expect(tester.renderObject<RenderParagraph>(name).didExceedMaxLines, isFalse);
      final box = find.ancestor(of: name, matching: find.byType(InputDecorator));
      expect(tester.getSize(box).width, greaterThan(AddCostSheet.categoryWidth));
    });

    // Johannes, M2 test: the emoji is optional, and any emoji can be picked.
    testWidgets('add Cost: a new category, its emoji optional, from the full picker', (tester) async {
      await start(tester, admin: true);
      await open(tester);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));

      await tap(tester, find.text('Maintenance'));
      await tap(tester, find.text('new Category'));
      expect(find.byType(NewCategoryDialog), findsOneWidget);
      final box = find.descendant(of: find.byType(NewCategoryDialog), matching: find.byType(EmojiBox));

      // Every emoji, by category, with a search.
      await tap(tester, box);
      expect(find.byType(EmojiPickerSheet), findsOneWidget);
      expect(find.text('Choose an emoji'), findsOneWidget);
      expect(find.byType(EmojiPicker), findsOneWidget);
      expect(find.text('no emoji'), findsNothing);
      await tap(tester, find.text('🙂'));
      expect(find.byType(EmojiPickerSheet), findsNothing);
      expect(find.descendant(of: box, matching: find.text('🙂')), findsOneWidget);

      // "no emoji" takes it away again.
      await tap(tester, box);
      await tap(tester, find.text('No emoji'));
      expect(find.descendant(of: box, matching: find.text('🙂')), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Servers');
      backend.answerAt('POST', '/v1/admin/cost-categories', {'id': 2, 'emoji': null, 'name': 'Servers'}, status: 201);
      await tap(tester, find.descendant(of: find.byType(NewCategoryDialog), matching: find.text('Save')));

      final post = backend.requests.lastWhere((r) => r.url.path == '/v1/admin/cost-categories' && r.method == 'POST');
      expect(jsonDecode(post.body), {'emoji': null, 'name': 'Servers'});
      expect(find.byType(NewCategoryDialog), findsNothing);
      expect(find.text('Servers'), findsOneWidget);
      expect(find.text('Maintenance'), findsNothing);
    });

    // Round 4: every popup on Costs & Tips ends where it should, and none
    // opens twice.
    testWidgets('add Cost: menu, new Category and emoji picker each return to the one below; Cancel ends on the screen', (tester) async {
      await start(tester, admin: true);
      await open(tester);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      final plus = find.byTooltip('add Cost');
      await tap(tester, plus);
      expect(find.byType(AddCostSheet), findsOneWidget);

      await tap(tester, find.text('Maintenance'));
      await tap(tester, find.text('new Category'));
      final dialog = find.byType(NewCategoryDialog);
      final box = find.descendant(of: dialog, matching: find.byType(EmojiBox));
      await tap(tester, box);
      await tester.tap(find.text('🙂'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      // The picker slides away: a tap on the box opens no second one.
      await tester.tap(box, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(EmojiPickerSheet), findsNothing);
      expect(dialog, findsOneWidget);

      await tap(tester, find.descendant(of: dialog, matching: find.text('Cancel')));
      expect(dialog, findsNothing);
      expect(find.byType(AddCostSheet), findsOneWidget);

      await tester.tap(find.descendant(of: find.byType(AddCostSheet), matching: find.text('Cancel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      // The sheet slides away: a tap on + opens no second one.
      await tester.tap(plus, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(AddCostSheet), findsNothing);
      expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
    });

    testWidgets('a failed save keeps the sheet open with the error', (tester) async {
      await start(tester, admin: true);
      await open(tester);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));
      await tester.enterText(find.widgetWithText(TextField, 'Description'), 'Fee');
      await tester.enterText(find.widgetWithText(TextField, 'Cost'), '5');
      backend.offlineAt('POST', '/v1/admin/costs');
      await tap(tester, find.text('Save'));
      expect(find.byType(AddCostSheet), findsOneWidget);
      expect(find.textContaining('connection'), findsWidgets);
    });

    testWidgets('tapping a manual cost opens edit Cost with its values; Save sends them all', (tester) async {
      await start(tester, admin: true);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await open(
        tester,
        costs: {
          'totalCents': 800,
          'items': <Object>[],
          'manual': [manualCost(5, '2026-11-01', 'Server', 700), manualCost(4, '2026-10-01', 'Domain', 100)],
        },
      );
      await tap(tester, find.text('Server'));
      expect(find.byType(AddCostSheet), findsOneWidget);
      expect(find.text('edit Cost'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Server'), findsOneWidget);
      expect(find.widgetWithText(TextField, '7'), findsOneWidget);
      expect(find.descendant(of: find.byType(AddCostSheet), matching: find.text('Maintenance')), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Server'), 'Server for a year');
      await tester.enterText(find.widgetWithText(TextField, '7'), '12.50');
      backend.answerAt('PUT', '/v1/admin/costs/5', manualCost(5, '2026-11-01', 'Server for a year', 1250));
      backend.answerAt('GET', '/v1/costs', {
        'totalCents': 1350,
        'items': <Object>[],
        'manual': [manualCost(5, '2026-11-01', 'Server for a year', 1250), manualCost(4, '2026-10-01', 'Domain', 100)],
      });
      await tap(tester, find.text('Save'));

      final put = backend.requests.lastWhere((r) => r.method == 'PUT');
      expect(put.url.path, '/v1/admin/costs/5');
      expect(jsonDecode(put.body), {'date': '2026-11-01', 'categoryId': 1, 'description': 'Server for a year', 'amountCents': 1250});
      expect(find.byType(AddCostSheet), findsNothing);
      expect(find.text('Server for a year'), findsOneWidget);
      expect(find.text('13.50 \$'), findsWidgets);
    });

    testWidgets('edit Cost: Delete asks, then deletes it', (tester) async {
      await start(tester, admin: true);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await open(
        tester,
        costs: {
          'totalCents': 800,
          'items': <Object>[],
          'manual': [manualCost(5, '2026-11-01', 'Server', 700), manualCost(4, '2026-10-01', 'Domain', 100)],
        },
      );
      await tap(tester, find.text('Server'));
      await tap(tester, find.text('Delete'));
      expect(find.text('Delete this cost?'), findsOneWidget);
      await tap(tester, find.text('Keep'));
      expect(backend.requests.where((r) => r.method == 'DELETE'), isEmpty);
      expect(find.byType(AddCostSheet), findsOneWidget);

      await tap(tester, find.text('Delete'));
      backend.answerAt('DELETE', '/v1/admin/costs/5', {'id': 5});
      backend.answerAt('GET', '/v1/costs', {
        'totalCents': 100,
        'items': <Object>[],
        'manual': [manualCost(4, '2026-10-01', 'Domain', 100)],
      });
      await tap(tester, find.descendant(of: find.byType(Dialog), matching: find.text('Delete')));
      expect(backend.requests.any((r) => r.method == 'DELETE' && r.url.path == '/v1/admin/costs/5'), isTrue);
      expect(find.byType(AddCostSheet), findsNothing);
      expect(find.text('Server'), findsNothing);
      expect(find.text('1 \$'), findsWidgets);
    });

    testWidgets('add Tip: needs a title and an amount, the emoji is optional; the tip shows this month', (tester) async {
      await start(tester, admin: true);
      await open(tester);
      await tap(tester, find.text('Tips'));
      await tap(tester, find.byTooltip('add Tip'));
      expect(find.byType(AddTipSheet), findsOneWidget);
      // Settings-22: the Tip box starts where the Title box starts.
      final titleLeft = tester.getTopLeft(find.widgetWithText(TextField, 'Title')).dx;
      expect(tester.getTopLeft(find.widgetWithText(TextField, 'Tip').first).dx, closeTo(titleLeft, 0.5));

      await tap(tester, find.text('Save'));
      expect(find.text('Enter a title.'), findsOneWidget);
      expect(find.text('Enter an amount like 50 or 49.99.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Thanks from Max');
      await tester.enterText(find.widgetWithText(TextField, 'Tip'), '20');
      await tester.pump();
      backend.answerAt('POST', '/v1/admin/tips', {...manualTip(3, _today(), '', 'Thanks from Max', 2000), 'name': 'Thanks from Max', 'emoji': null}, status: 201);
      backend.answerAt('GET', '/v1/tips', tipsJson([{...manualTip(3, _today(), '', 'Thanks from Max', 2000), 'name': 'Thanks from Max', 'emoji': null}]));
      await tap(tester, find.text('Save'));

      final post = backend.requests.lastWhere((r) => r.url.path == '/v1/admin/tips');
      expect(jsonDecode(post.body), {'date': _today(), 'emoji': null, 'title': 'Thanks from Max', 'amountCents': 2000});
      expect(find.byType(AddTipSheet), findsNothing);
      expect(find.text('Thanks from Max'), findsOneWidget);
      expect(find.text('today'), findsOneWidget);
      final l = CommunityLocalizations.forLocale(const Locale('en'));
      expect(find.text(l.monthNames[DateTime.now().month - 1]), findsOneWidget);
    });

    testWidgets('add Tip: an emoji from the picker goes with the tip', (tester) async {
      await start(tester, admin: true);
      await open(tester);
      await tap(tester, find.text('Tips'));
      await tap(tester, find.byTooltip('add Tip'));
      await tap(tester, find.byType(EmojiBox));
      await tap(tester, find.text('🙂'));
      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Thanks from Max');
      await tester.enterText(find.widgetWithText(TextField, 'Tip'), '20');
      await tester.pump();
      backend.answerAt('POST', '/v1/admin/tips', manualTip(3, _today(), '🙂', 'Thanks from Max', 2000), status: 201);
      backend.answerAt('GET', '/v1/tips', tipsJson([manualTip(3, _today(), '🙂', 'Thanks from Max', 2000)]));
      await tap(tester, find.text('Save'));
      final post = backend.requests.lastWhere((r) => r.url.path == '/v1/admin/tips');
      expect(jsonDecode(post.body)['emoji'], '🙂');
      expect(find.text('🙂 Thanks from Max'), findsOneWidget);
    });

    testWidgets('a manual tip opens edit Tip to change or delete it; a Stripe tip does not open', (tester) async {
      await start(tester, admin: true);
      await open(
        tester,
        tips: tipsJson([
          manualTip(3, '2026-11-02', '🍕', 'Pizza', 2000),
          tip('☕️ Coffee Tip', 289, DateTime(2026, 11, 1, 12)),
        ]),
      );
      await tap(tester, find.text('Tips'));
      await tap(tester, find.text('☕️ Coffee Tip'));
      expect(find.byType(AddTipSheet), findsNothing);

      await tap(tester, find.text('🍕 Pizza'));
      expect(find.text('edit Tip'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Pizza'), findsOneWidget);
      expect(find.widgetWithText(TextField, '20'), findsOneWidget);
      expect(find.descendant(of: find.byType(EmojiBox), matching: find.text('🍕')), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Pizza'), 'Pizza from Max');
      backend.answerAt('PUT', '/v1/admin/tips/3', manualTip(3, '2026-11-02', '🍕', 'Pizza from Max', 2000));
      backend.answerAt('GET', '/v1/tips', tipsJson([manualTip(3, '2026-11-02', '🍕', 'Pizza from Max', 2000)]));
      await tap(tester, find.text('Save'));
      final put = backend.requests.lastWhere((r) => r.method == 'PUT');
      expect(put.url.path, '/v1/admin/tips/3');
      expect(jsonDecode(put.body), {'date': '2026-11-02', 'emoji': '🍕', 'title': 'Pizza from Max', 'amountCents': 2000});
      expect(find.text('🍕 Pizza from Max'), findsOneWidget);

      await tap(tester, find.text('🍕 Pizza from Max'));
      await tap(tester, find.text('Delete'));
      expect(find.text('Delete this tip?'), findsOneWidget);
      backend.answerAt('DELETE', '/v1/admin/tips/3', {'id': 3});
      backend.answerAt('GET', '/v1/tips', tipsJson([tip('☕️ Coffee Tip', 289, DateTime(2026, 11, 1, 12))]));
      await tap(tester, find.descendant(of: find.byType(Dialog), matching: find.text('Delete')));
      expect(backend.requests.any((r) => r.method == 'DELETE' && r.url.path == '/v1/admin/tips/3'), isTrue);
      expect(find.text('🍕 Pizza from Max'), findsNothing);
      expect(find.text('2.89 \$'), findsWidgets);
    });
  });

  test('manual costs sort after feedback of the same day, newest first', () {
    final costs = CostsSummary.fromJson({
      'totalCents': 0,
      'items': [feedbackJson(7), feedbackJson(2)], // 8 Nov and 3 Nov, 10:00 UTC
      'manual': [manualCost(1, '2026-11-08', 'a', 1), manualCost(2, '2026-11-01', 'b', 1)],
    });
    final order = [
      for (final e in CostsTipsController.mergeCosts(costs))
        switch (e) {
          FeedbackCostEntry(:final item) => '#${item.number}',
          ManualCostEntry(:final cost) => cost.description,
        },
    ];
    expect(order, ['#7', 'a', '#2', 'b']);
  });

  test('costs group by month: a feedback by its date, a manual cost by its day', () {
    final costs = CostsSummary.fromJson({
      'totalCents': 0,
      'items': [
        feedbackJson(7, costCents: 30), // 8 Nov 2026
        {...feedbackJson(2, costCents: 5000), 'createdAt': '2025-12-31T10:00:00.000Z'},
      ],
      'manual': [manualCost(1, '2026-11-08', 'a', 100), manualCost(2, '2026-01-01', 'b', 700)],
    });
    final years = CostsTipsController.groupByMonth(
      CostsTipsController.mergeCosts(costs),
      time: (e) => e.time,
      cents: (e) => e.cents,
    );
    expect(years.map((y) => (y.year, y.totalCents)), [(2026, 830), (2025, 5000)]);
    expect(years.first.months.map((m) => (m.month, m.totalCents)), [(11, 130), (1, 700)]);
    expect(years.first.months.first.rows.map((e) => e.cents), [30, 100], reason: 'feedback before a manual cost of its day');
  });

  test('a manual tip keeps its day in every time zone', () {
    final tip = Tip.fromJson(manualTip(1, '2026-01-01', '🍕', 'x', 1));
    expect(tip.localTime, DateTime(2026, 1, 1));
    expect(CostsTipsController.groupTips([tip]).single.months.single.month, 1);
  });

  test('day ages count calendar days', () {
    final l = CommunityLocalizations.forLocale(const Locale('en'));
    final now = DateTime(2026, 11, 11, 0, 5);
    expect(formatDayAge(l, DateTime(2026, 11, 11), now: now), 'today');
    expect(formatDayAge(l, DateTime(2026, 11, 10), now: now), '1d ago');
    expect(formatDayAge(l, DateTime(2026, 8, 1), now: now), '3mo ago');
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
    expect(years.first.months.first.rows.map((t) => t.name), ['c', 'a']);
  });

  group('5 languages at 320 px, light and dark', () {
    for (final code in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final dark in [false, true]) {
        testWidgets('$code ${dark ? 'dark' : 'light'}: rows, both tabs and the empty states fit', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final l = CommunityLocalizations.forLocale(Locale(code));
          await start(tester, locale: Locale(code), dark: dark, admin: true);
          expect(find.text(sentenceCase(l.giveTip)), findsOneWidget);

          await open(
            tester,
            row: l.costsTips,
            costs: {
              ...costsJson({2: 1234567, 3: 50}),
              'manual': [manualCost(5, '2026-01-01', 'A long description of a cost that goes on and on', 9999999)],
            },
            tips: tipsJson([
              tip('☕️ A very long coffee tip name for testing', 99999, DateTime(2026, 9, 3)),
              manualTip(2, '2026-09-01', '🍰', 'Twenty-five letters long!', 9999999),
            ]),
          );
          expect(find.byType(FeedbackCard), findsNWidgets(2));
          // January's cost is further down, under its own month.
          await tester.scrollUntilVisible(
            find.byType(ManualCostRow),
            200,
            scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first,
          );
          expect(find.byType(ManualCostRow), findsOneWidget);
          expect(tester.takeException(), isNull);

          backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
          await tap(tester, find.byTooltip(l.addCost));
          expect(find.byType(AddCostSheet), findsOneWidget);
          await tap(tester, find.text(sentenceCase(l.save)));
          expect(find.text(l.enterDescription), findsOneWidget);
          expect(tester.takeException(), isNull);
          // The sheet scrolls on a small phone.
          await tester.ensureVisible(find.text(sentenceCase(l.cancel)));
          await tap(tester, find.text(sentenceCase(l.cancel)));
          expect(find.byType(AddCostSheet), findsNothing);

          await tap(tester, find.text(l.tipsTab));
          expect(find.byType(TipRow), findsNWidgets(2));
          expect(find.text(l.monthNames[8]), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tap(tester, find.byTooltip(l.addTip));
          await tap(tester, find.text(sentenceCase(l.save)));
          expect(find.text(l.enterTitle), findsOneWidget);
          await tap(tester, find.byType(EmojiBox));
          expect(find.text(sentenceCase(l.chooseEmoji)), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tapAt(const Offset(5, 5));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(sentenceCase(l.cancel)));
          await tap(tester, find.text(sentenceCase(l.cancel)));
          expect(find.byType(AddTipSheet), findsNothing);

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

  group('currency', () {
    Map<String, dynamic> eurCosts() {
      final costs = costsJson({2: 5000, 7: 30});
      return {
        ...costs,
        'currency': 'eur',
        'totalCents': 5030 + 700,
        'items': [for (final i in costs['items'] as List) {...i as Map<String, dynamic>, 'currency': 'eur'}],
        'manual': [manualCost(5, '2026-11-01', 'Server', 700)],
      };
    }

    testWidgets('a EUR backend: totals, cards, manual costs and tips show €', (tester) async {
      await start(tester);
      final now = DateTime.now();
      await open(
        tester,
        costs: eurCosts(),
        tips: {...tipsJson([tip('☕️ Coffee Tip', 289, now.subtract(const Duration(hours: 1)))]), 'currency': 'eur'},
      );
      expect(_total('57.30 €'), findsOneWidget);
      expect(find.text('💰 50 €'), findsOneWidget);
      expect(find.text('💰 7 €'), findsOneWidget);
      expect(find.textContaining('\$'), findsNothing);

      await tap(tester, find.text('Tips'));
      expect(find.text('2.89 €'), findsWidgets);
      expect(find.textContaining('\$'), findsNothing);
    });

    testWidgets('German with EUR: decimal comma, € after the amount', (tester) async {
      await start(tester, locale: const Locale('de'));
      await open(tester, costs: eurCosts(), row: CommunityLocalizations.forLocale(const Locale('de')).costsTips);
      expect(_total('57,30 €', label: CommunityLocalizations.forLocale(const Locale('de')).total), findsOneWidget);
      expect(find.text('💰 0,30 €'), findsOneWidget);
    });

    testWidgets('admin add Cost and add Tip show the backend\'s currency', (tester) async {
      await start(tester, admin: true);
      await open(tester, costs: eurCosts(), tips: {...tipsJson([]), 'currency': 'eur'});
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));
      expect(find.descendant(of: find.byType(AddCostSheet), matching: find.text('€')), findsOneWidget);
      await tap(tester, find.text('Cancel'));

      await tap(tester, find.text('Tips'));
      await tap(tester, find.byTooltip('add Tip'));
      expect(find.descendant(of: find.byType(AddTipSheet), matching: find.text('€')), findsOneWidget);
    });

    testWidgets('without a currency in the answer, amounts show \$', (tester) async {
      await start(tester, admin: true);
      await open(tester, costs: costsJson({2: 5000}));
      expect(find.text('50 \$'), findsWidgets);
      backend.answerAt('GET', '/v1/admin/cost-categories', _categories);
      await tap(tester, find.byTooltip('add Cost'));
      expect(find.descendant(of: find.byType(AddCostSheet), matching: find.text('\$')), findsOneWidget);
    });
  });
}
