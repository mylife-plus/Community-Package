import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/data/models/feedback_query.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/feedback_list/presentation/feedback_list_screen.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _id = '0b5e7c2a-1111-4222-8333-444455556666';
const _config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory');

void main() {
  late FakeBackend backend;
  late BuildContext hostContext;

  setUp(() => SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true}));
  tearDown(CommunityPackage.reset);

  Future<void> start(WidgetTester tester, {Locale locale = const Locale('en'), bool dark = true}) async {
    backend = FakeBackend();
    await CommunityPackage.init(_config);
    CommunityDependencies.register(
      _config,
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

  http.Request lastList() => backend.requests.lastWhere((r) => r.url.path == '/v1/feedback');

  Future<void> openProgress(WidgetTester tester, Map<String, dynamic> page, {String row = 'Follow the Progress'}) async {
    backend.answerAt('GET', '/v1/feedback', page);
    await tap(tester, find.text(sentenceCase(row)));
  }

  final screens = find.byType(FeedbackListScreen, skipOffstage: false);

  testWidgets('lists only feedback with a status, under 💪 Progress, without the My History icon', (tester) async {
    await start(tester);
    await openProgress(tester, {
      'items': [feedbackJson(2, status: 'in_progress', costCents: 5000), feedbackJson(4, status: 'planned')],
      'nextCursor': null,
    });

    expect(lastList().url.queryParameters, {'progress': '1', 'lang': 'en'});
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('💪'), findsWidgets);
    expect(find.byType(FeedbackCard), findsNWidgets(2));
    expect(find.text('in progress'), findsOneWidget);
    expect(find.text('planned'), findsOneWidget);
    expect(find.byTooltip(RegExp('^My History')), findsNothing);
    expect(find.byTooltip('new Feedback'), findsOneWidget);
    expect(find.byTooltip('Sort'), findsOneWidget);
    expect(find.byTooltip('Filter'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
  });

  testWidgets('sort, filter and search keep the list to feedback with a status', (tester) async {
    await start(tester);
    await openProgress(tester, pageJson([2]));

    backend.answerAt('GET', '/v1/feedback', pageJson([2]));
    await tap(tester, find.byTooltip('Sort'));
    await tap(tester, find.text('Most hearts'));
    expect(lastList().url.queryParameters, {'progress': '1', 'sort': 'reactions', 'lang': 'en'});
    await tester.tapAt(const Offset(5, 500));
    await tester.pumpAndSettle();

    backend.answerAt('GET', '/v1/feedback', pageJson([2]));
    await tap(tester, find.byTooltip('Filter'));
    await tap(tester, find.text('done'));
    expect(lastList().url.queryParameters, {'progress': '1', 'sort': 'reactions', 'status': 'done', 'lang': 'en'});
    await tester.tapAt(const Offset(5, 500));
    await tester.pumpAndSettle();

    backend.answerAt('GET', '/v1/feedback', pageJson([]));
    await tap(tester, find.byTooltip('Search'));
    await tester.enterText(find.byType(TextField), 'scan');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(lastList().url.queryParameters, {
      'progress': '1',
      'sort': 'reactions',
      'status': 'done',
      'q': 'scan',
      'lang': 'en',
    });
    expect(find.text('Nothing found'), findsOneWidget);
  });

  testWidgets('says when nothing has a status yet', (tester) async {
    await start(tester);
    await openProgress(tester, pageJson([]));
    expect(find.text('Nothing planned yet'), findsOneWidget);
    expect(find.text('Feedback shows here once it is planned.'), findsOneWidget);
  });

  testWidgets('a post from its + lands on All Feedback; back returns to Progress', (tester) async {
    await start(tester);
    await openProgress(tester, pageJson([2]));
    await tap(tester, find.byTooltip('new Feedback'));

    await tap(tester, find.text('Idea'));
    await tester.enterText(find.byType(TextField), 'Dark icon');
    await tester.pumpAndSettle();
    backend.answerAt('POST', '/v1/feedback', feedbackJson(6, isMine: true), status: 201);
    // All Feedback loads, and Progress underneath reloads after the post.
    backend.answerAt('GET', '/v1/feedback', pageJson([6, 5]));
    backend.answerAt('GET', '/v1/feedback', pageJson([6, 5]));
    await tap(tester, find.widgetWithText(RefreshButton, 'Submit'));

    final top = tester.widget<FeedbackListScreen>(screens.last);
    expect(top.scope, FeedbackScope.all);
    expect(find.text('Thanks! Posted as #6'), findsOneWidget);
    expect(find.text('Feedback 6'), findsOneWidget);

    await tap(tester, find.byTooltip('Back').last);
    expect(tester.widget<FeedbackListScreen>(screens.last).scope, FeedbackScope.progress);
  });

  group('5 languages at 320 px, light and dark', () {
    for (final code in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final dark in [false, true]) {
        testWidgets('$code ${dark ? 'dark' : 'light'}: the row, the list and the empty state fit', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final l = CommunityLocalizations.forLocale(Locale(code));
          await start(tester, locale: Locale(code), dark: dark);

          await openProgress(tester, {
            'items': [
              feedbackJson(2, status: 'in_progress', costCents: 12000, commentCount: 12, reactionCount: 10),
              feedbackJson(3, status: 'planned'),
            ],
            'nextCursor': null,
          }, row: l.followProgress);
          expect(find.text(l.progress), findsOneWidget);
          expect(find.byType(FeedbackCard), findsNWidgets(2));
          expect(tester.takeException(), isNull);

          await tap(tester, find.byTooltip(l.back).last);
          await openProgress(tester, pageJson([]), row: l.followProgress);
          expect(find.text(l.emptyProgressTitle), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
