import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/core/widgets/unread_dot.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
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

final _dots = find.byType(UnreadDot);

void main() {
  late FakeBackend backend;
  late BuildContext hostContext;

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(CommunityPackage.reset);

  Future<void> start(WidgetTester tester, {String? anonId = _id, Set<int> unread = const {}}) async {
    backend = FakeBackend()..unreadNumbers.addAll(unread);
    await CommunityPackage.init(_config);
    CommunityDependencies.register(
      _config,
      adminTokenStore: MemoryAdminTokenStore(),
      httpClient: backend.client,
      anonIdSource: FakeAnonIdSource(id: anonId),
    );
    await CommunityPackage.refreshUnread();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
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

  Future<void> back(WidgetTester tester) => tap(tester, find.byTooltip('Back').last);

  Future<void> openAllFeedback(WidgetTester tester) async {
    backend.answerAt('GET', '/v1/feedback', pageJson([5, 3]));
    await tap(tester, find.text('All Feedback'));
  }

  Future<void> openMyHistory(WidgetTester tester, List<Map<String, dynamic>> items) async {
    backend.answerAt('GET', '/v1/feedback', {'items': items, 'nextCursor': null});
    await tap(tester, find.byTooltip(RegExp('^My History')));
  }

  http.Request lastList(FakeBackend backend) => backend.requests.lastWhere((r) => r.url.path == '/v1/feedback');

  final myHistoryRequest = predicate<Map<String, String>>((q) => q['mine'] == '1', 'asks for mine=1');

  testWidgets('refreshed header: a line person icon before the title, the 🗑 a round 48 line icon in the error colour', (
    tester,
  ) async {
    await start(tester);
    await openAllFeedback(tester);
    await openMyHistory(tester, [feedbackJson(3, isMine: true), feedbackJson(2, isMine: true)]);

    final appBar = find.byType(AppBar).last;
    expect(find.descendant(of: appBar, matching: find.text('My History')), findsOneWidget);
    expect(find.descendant(of: appBar, matching: find.byIcon(Icons.person_outline_rounded)), findsOneWidget);
    final trash = find.byIcon(Icons.delete_outline_rounded);
    expect(trash, findsOneWidget);
    final button = find.ancestor(of: trash, matching: find.byType(RefreshIconButton));
    expect(tester.widget<RefreshIconButton>(button).tonal, isFalse);
    expect(tester.getSize(find.ancestor(of: trash, matching: find.byType(InkWell)).first), const Size(48, 48));
    expect(tester.getRect(button).right, tester.getSize(appBar).width - 8);
    final background = Theme.of(tester.element(trash)).scaffoldBackgroundColor;
    expect(RefreshColors.contrast(tester.widget<RefreshIconButton>(button).color!, background), greaterThanOrEqualTo(3));
  });

  testWidgets('the dot follows the path, and opening the item clears it all the way back', (tester) async {
    await start(tester, unread: {3});
    expect(CommunityPackage.hasUnread.value, isTrue);
    expect(CommunityPackage.unreadCount.value, 1);

    // Community App: the count on "all Feedback".
    final row = find.ancestor(of: find.text('All Feedback'), matching: find.byType(Row)).first;
    expect(find.descendant(of: row, matching: find.text('1')), findsOneWidget);

    // All Feedback: the dot on the My History icon.
    await openAllFeedback(tester);
    expect(find.byTooltip('My History, New updates'), findsOneWidget);
    expect(_dots, findsOneWidget);

    // My History: the card's dots.
    await openMyHistory(tester, [
      feedbackJson(3, isMine: true, status: 'planned', unreadComments: true, unreadStatus: true, commentCount: 1),
      feedbackJson(2, isMine: true),
    ]);
    expect(lastList(backend).url.queryParameters, myHistoryRequest);
    expect(find.text('My History'), findsOneWidget);
    final card3 = find.ancestor(of: find.text('#3'), matching: find.byType(FeedbackCard));
    final card2 = find.ancestor(of: find.text('#2'), matching: find.byType(FeedbackCard));
    expect(find.descendant(of: card3, matching: find.byType(UnreadDot)), findsNWidgets(3));
    expect(find.descendant(of: card2, matching: find.byType(UnreadDot)), findsNothing);

    // Opening it marks it seen.
    backend.answerAt('GET', '/v1/feedback/3', feedbackJson(3, isMine: true, status: 'planned', unreadComments: true));
    backend.answerAt('GET', '/v1/feedback/3/comments', commentPageJson([commentJson(1)]));
    await tap(tester, find.text('Feedback 3'));
    expect(find.byType(FeedbackDetailScreen), findsOneWidget);
    expect(backend.requests.where((r) => r.method == 'POST' && r.url.path == '/v1/feedback/3/seen'), hasLength(1));
    expect(CommunityPackage.hasUnread.value, isFalse);

    await back(tester);
    expect(find.descendant(of: card3, matching: find.byType(UnreadDot)), findsNothing);
    await back(tester);
    expect(find.byTooltip('My History'), findsOneWidget);
    expect(_dots, findsNothing);
    await back(tester);
    expect(find.descendant(of: row, matching: find.text('1')), findsNothing);
  });

  testWidgets('My History has no + and its 🗑 unlinks the ID after the popup', (tester) async {
    await start(tester);
    await openAllFeedback(tester);
    expect(find.byTooltip('new Feedback'), findsOneWidget);
    await openMyHistory(tester, [feedbackJson(4, isMine: true)]);

    expect(find.byTooltip('new Feedback'), findsNothing);
    await tap(tester, find.byTooltip('Unlink your ID'));
    // The ID may break after its hyphens (zero-width spaces).
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().replaceAll('\u200B', '') ==
                'This will unlink your account ($_id) from all past feedback and comments. '
                    'Once deleted, this cannot be reversed.',
      ),
      findsOneWidget,
    );

    // Cancel changes nothing.
    await tap(tester, find.text('Cancel'));
    expect(backend.requests.where((r) => r.url.path == '/v1/me/unlink'), isEmpty);

    await tap(tester, find.byTooltip('Unlink your ID'));
    backend.answerAt('POST', '/v1/me/unlink', {'feedback': 1, 'comments': 0, 'reactions': 0});
    backend.answerAt('GET', '/v1/feedback', pageJson([]));
    await tap(tester, find.text('Delete'));

    final unlink = backend.requests.singleWhere((r) => r.url.path == '/v1/me/unlink');
    expect(unlink.method, 'POST');
    expect(unlink.headers['X-Anon-Id'], _id);
    expect(find.text('Your ID is unlinked from your past feedback and comments.'), findsOneWidget);
    expect(find.text('Nothing posted yet'), findsOneWidget);
    expect(find.byTooltip('Unlink your ID'), findsNothing);
    expect(lastList(backend).url.queryParameters, myHistoryRequest);
  });

  testWidgets('a failed unlink says why and keeps the list', (tester) async {
    await start(tester);
    await openAllFeedback(tester);
    await openMyHistory(tester, [feedbackJson(4, isMine: true)]);
    await tap(tester, find.byTooltip('Unlink your ID'));
    backend.offlineAt('POST', '/v1/me/unlink');
    await tap(tester, find.text('Delete'));

    expect(find.text('Feedback 4'), findsOneWidget);
    expect(find.byTooltip('Unlink your ID'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('no 🗑 without an ID or without items', (tester) async {
    await start(tester, anonId: null);
    await openAllFeedback(tester);
    await openMyHistory(tester, []);
    expect(find.text('Nothing posted yet'), findsOneWidget);
    expect(find.byTooltip('Unlink your ID'), findsNothing);
    expect(backend.requests.where((r) => r.url.path == '/v1/me/unread'), isEmpty);
  });

  testWidgets('no 🗑 with an ID but nothing posted', (tester) async {
    await start(tester);
    await openAllFeedback(tester);
    await openMyHistory(tester, []);
    expect(find.byTooltip('Unlink your ID'), findsNothing);
  });

  testWidgets('closing the community screens asks for the dots again', (tester) async {
    await start(tester);
    expect(CommunityPackage.hasUnread.value, isFalse);
    backend.unreadNumbers.add(9);
    await tap(tester, find.byTooltip('Back'));
    expect(CommunityPackage.hasUnread.value, isTrue);
    expect(CommunityPackage.unreadCount.value, 1);
  });

  group('card dots (Settings-17)', () {
    final now = DateTime.utc(2026, 11, 10);

    Future<void> card(WidgetTester tester, FeedbackItem item) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: Center(
              child: SizedBox(width: 378, child: FeedbackCard(item: item, now: now)),
            ),
          ),
        ),
      );
    }

    FeedbackItem item({bool comments = false, bool status = false, FeedbackStatus? state = FeedbackStatus.done}) =>
        FeedbackItem.fromJson(
          feedbackJson(
            2,
            isMine: true,
            status: switch (state) {
              null => null,
              FeedbackStatus.inProgress => 'in_progress',
              _ => state.name,
            },
            costCents: 5000,
            commentCount: 1,
            unreadComments: comments,
            unreadStatus: status,
          ),
        );

    testWidgets('none on a read card', (tester) async {
      await card(tester, item());
      expect(_dots, findsNothing);
    });

    testWidgets('top right after the age, on 💬 and before 💰', (tester) async {
      final semantics = tester.ensureSemantics();
      await card(tester, item(comments: true, status: true));
      expect(_dots, findsNWidgets(3));

      final age = tester.getRect(find.textContaining(' ago'));
      final rects = [for (final e in _dots.evaluate()) tester.getRect(find.byWidget(e.widget))];
      final top = rects.firstWhere((r) => r.center.dy < age.bottom);
      expect(top.left, greaterThan(age.right));
      expect(top.size, const Size(11, 11));

      final comment = tester.getRect(find.text('💬'));
      final commentDot = rects.firstWhere((r) => (r.center - comment.topRight).distance < 1);
      expect(commentDot.size, const Size(11, 11));

      final cost = tester.getRect(find.textContaining('50 \$'));
      final statusDot = rects.firstWhere((r) => r != top && r != commentDot);
      expect(cost.left - statusDot.right, moreOrLessEquals(12, epsilon: 0.01));
      // Read out with the card.
      expect(find.bySemanticsLabel(RegExp('New status')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('New updates')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('1 comment, New comments')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('only the comment dot for new comments', (tester) async {
      final semantics = tester.ensureSemantics();
      await card(tester, item(comments: true));
      expect(_dots, findsNWidgets(2));
      expect(find.bySemanticsLabel(RegExp('New status')), findsNothing);
      semantics.dispose();
    });

    testWidgets('no status dot once the status is gone', (tester) async {
      await card(tester, item(status: true, state: null));
      expect(_dots, findsOneWidget);
    });
  });

  group('5 languages at 320 px, light and dark', () {
    for (final code in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final dark in [false, true]) {
        testWidgets('$code ${dark ? 'dark' : 'light'}: the path, My History and the Unlink popup fit', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final l = CommunityLocalizations.forLocale(Locale(code));
          backend = FakeBackend()..unreadNumbers.add(3);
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
              locale: Locale(code),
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
          expect(find.text('1'), findsOneWidget);

          backend.answerAt('GET', '/v1/feedback', pageJson([3]));
          await tap(tester, find.text(sentenceCase(l.allFeedback)));
          expect(_dots, findsOneWidget);

          backend.answerAt('GET', '/v1/feedback', {
            'items': [
              feedbackJson(3, isMine: true, status: 'in_progress', costCents: 12000, commentCount: 12,
                  reactionCount: 10, unreadComments: true, unreadStatus: true),
            ],
            'nextCursor': null,
          });
          await tap(tester, find.byTooltip(RegExp('^${RegExp.escape(l.screenMyHistory)}')));
          expect(find.text(sentenceCase(l.myHistoryTitle)), findsOneWidget);
          expect(_dots, findsNWidgets(3));

          await tap(tester, find.byTooltip(l.unlinkId));
          // The ID may break after its hyphens (zero-width spaces).
          expect(
            find.byWidgetPredicate(
              (w) => w is RichText && w.text.toPlainText().replaceAll('\u200B', '') == l.unlinkConfirm(_id),
            ),
            findsOneWidget,
          );
          expect(find.text(sentenceCase(l.delete)), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
