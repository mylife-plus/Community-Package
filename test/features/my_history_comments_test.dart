import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/navigation/community_navigator.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/features/feedback_detail/presentation/comment_thread.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/feedback_list/presentation/my_comment_card.dart';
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
const _myComments = '/v1/me/comments';

/// One of the user's comments as `/me/comments` sends it.
Map<String, dynamic> myCommentJson(int id, int number, {int? parentId, String? text, String type = 'idea'}) => {
  'id': id,
  'parentId': parentId,
  'text': text ?? 'My comment $id',
  'edited': false,
  'createdAt': '2026-11-0${id % 9 + 1}T10:00:00.000Z',
  'feedback': feedbackJson(number, type: type),
};

Map<String, dynamic> myPage(List<Map<String, dynamic>> items, {String? nextCursor}) => {
  'items': items,
  'nextCursor': nextCursor,
};

void main() {
  late FakeBackend backend;
  late BuildContext hostContext;

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(CommunityPackage.reset);

  Future<void> start(WidgetTester tester, {String? anonId = _id, String? locale, bool dark = true}) async {
    backend = FakeBackend();
    await CommunityPackage.init(_config);
    CommunityDependencies.register(
      _config,
      adminTokenStore: MemoryAdminTokenStore(),
      httpClient: backend.client,
      anonIdSource: FakeAnonIdSource(id: anonId),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        locale: locale == null ? null : Locale(locale),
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
    unawaited(CommunityNavigator.open(hostContext, initialRoute: CommunityRoutes.myHistory));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens My History on its feedback, with [comments] queued for the
  /// comments list it asks for at once.
  Future<void> openMyHistory(
    WidgetTester tester, {
    List<Map<String, dynamic>> feedback = const [],
    Map<String, dynamic>? comments,
    String? anonId = _id,
    String? locale,
    bool dark = true,
  }) async {
    await start(tester, anonId: anonId, locale: locale, dark: dark);
    backend.answerAt('GET', '/v1/feedback', {'items': feedback, 'nextCursor': null});
    if (comments != null) backend.answerAt('GET', _myComments, comments);
    await tester.pumpAndSettle();
  }

  List<http.Request> commentRequests() => backend.requests.where((r) => r.url.path == _myComments).toList();

  /// The last comments request's parameters, without the language every
  /// request carries.
  Map<String, String> lastParams() => {...commentRequests().last.url.queryParameters}..remove('lang');

  testWidgets('a Feedback / Comments switch; Comments lists the user\'s comments with their feedback', (tester) async {
    await openMyHistory(
      tester,
      feedback: [feedbackJson(4, isMine: true)],
      comments: myPage([
        myCommentJson(12, 3, text: 'Same here on iPad', type: 'problem'),
        myCommentJson(11, 7, parentId: 10, text: 'Thanks, it works now'),
      ]),
    );

    expect(find.text('Feedback'), findsOneWidget);
    expect(find.text('Comments'), findsOneWidget);
    expect(find.text('Feedback 4'), findsOneWidget);
    expect(find.byType(MyCommentCard), findsNothing);
    // Asked once, with the user's ID, as the screen opened.
    expect(commentRequests(), hasLength(1));
    expect(commentRequests().single.headers['X-Anon-Id'], _id);
    expect(lastParams(), isEmpty);

    await tap(tester, find.text('Comments'));
    expect(find.byType(FeedbackCard), findsNothing);
    expect(find.byType(MyCommentCard), findsNWidgets(2));
    expect(find.text('Same here on iPad'), findsOneWidget);
    expect(find.text('Thanks, it works now'), findsOneWidget);
    // The feedback each is on: its number, type and text.
    final first = find.byType(MyCommentCard).first;
    expect(find.descendant(of: first, matching: find.text('#3')), findsOneWidget);
    expect(find.descendant(of: first, matching: find.text('Feedback 3')), findsOneWidget);
    expect(find.descendant(of: first, matching: find.text('⚠️')), findsOneWidget);
    // No filter for comments; sort and search stay.
    expect(find.byTooltip('Filter'), findsNothing);
    expect(find.byTooltip('Sort'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
    // Not asked again.
    expect(commentRequests(), hasLength(1));

    await tap(tester, find.text('Feedback'));
    expect(find.text('Feedback 4'), findsOneWidget);
    expect(find.byTooltip('Filter'), findsOneWidget);
  });

  testWidgets('sort offers newest and oldest; search applies to both lists', (tester) async {
    await openMyHistory(tester, feedback: [feedbackJson(4, isMine: true)], comments: myPage([myCommentJson(12, 3)]));
    await tap(tester, find.text('Comments'));

    await tap(tester, find.byTooltip('Sort'));
    expect(find.text('Newest'), findsOneWidget);
    expect(find.text('Oldest'), findsOneWidget);
    expect(find.text('Most hearts'), findsNothing);
    expect(find.text('Most comments'), findsNothing);
    backend.answerAt('GET', _myComments, myPage([myCommentJson(13, 3, text: 'Old one')]));
    await tap(tester, find.text('Oldest'));
    expect(lastParams(), {'sort': 'oldest'});
    expect(find.text('Old one'), findsOneWidget);

    await tap(tester, find.byTooltip('Search'));
    backend.answerAt('GET', '/v1/feedback', {'items': <Object>[], 'nextCursor': null});
    backend.answerAt('GET', _myComments, myPage([myCommentJson(14, 5, text: 'iPad crash')]));
    await tester.enterText(find.byType(TextField), 'ipad');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(lastParams(), {'sort': 'oldest', 'q': 'ipad'});
    final list = backend.requests.lastWhere((r) => r.url.path == '/v1/feedback');
    expect(list.url.queryParameters['q'], 'ipad');
    expect(find.text('iPad crash'), findsOneWidget);
  });

  testWidgets('loads the next page while scrolling', (tester) async {
    await openMyHistory(
      tester,
      comments: myPage([for (var i = 30; i > 20; i--) myCommentJson(i, 3)], nextCursor: 'c1'),
    );
    await tap(tester, find.text('Comments'));
    backend.answerAt('GET', _myComments, myPage([myCommentJson(5, 3, text: 'Last comment')]));
    await tester.scrollUntilVisible(find.text('Last comment'), 400, scrollable: find.byType(Scrollable).last);
    expect(lastParams(), {'cursor': 'c1'});
  });

  testWidgets('empty: its own message, and no 🗑 without feedback or comments', (tester) async {
    await openMyHistory(tester, comments: myPage([]));
    await tap(tester, find.text('Comments'));
    expect(find.text('No comments yet'), findsOneWidget);
    expect(find.text('Comments and replies you write show here.'), findsOneWidget);
    expect(find.byTooltip('Unlink your ID'), findsNothing);
  });

  testWidgets('comments alone are something to unlink; unlinking empties both lists', (tester) async {
    await openMyHistory(tester, comments: myPage([myCommentJson(12, 3)]));
    expect(find.text('Nothing posted yet'), findsOneWidget);
    expect(find.byTooltip('Unlink your ID'), findsOneWidget);

    await tap(tester, find.text('Comments'));
    await tap(tester, find.byTooltip('Unlink your ID'));
    backend.answerAt('POST', '/v1/me/unlink', {'feedback': 0, 'comments': 1, 'reactions': 0});
    backend.answerAt('GET', '/v1/feedback', {'items': <Object>[], 'nextCursor': null});
    await tap(tester, find.text('Delete'));
    expect(find.text('No comments yet'), findsOneWidget);
    expect(find.byTooltip('Unlink your ID'), findsNothing);
  });

  testWidgets('without an ID nothing is asked and nothing is listed', (tester) async {
    await openMyHistory(tester, anonId: null);
    await tap(tester, find.text('Comments'));
    expect(commentRequests(), isEmpty);
    expect(find.text('No comments yet'), findsOneWidget);
  });

  testWidgets('a failure shows the error with a retry', (tester) async {
    await start(tester);
    backend.answerAt('GET', '/v1/feedback', {'items': <Object>[], 'nextCursor': null});
    backend.offlineAt('GET', _myComments);
    await tester.pumpAndSettle();
    // Switching to the comments after a failure asks again.
    backend.offlineAt('GET', _myComments);
    await tap(tester, find.text('Comments'));
    expect(commentRequests(), hasLength(2));
    expect(find.text('Try again'), findsOneWidget);
    backend.answerAt('GET', _myComments, myPage([myCommentJson(12, 3, text: 'Back again')]));
    await tap(tester, find.text('Try again'));
    expect(find.text('Back again'), findsOneWidget);
  });

  testWidgets('tapping a reply opens its feedback with the thread open and the reply in view', (tester) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openMyHistory(tester, comments: myPage([myCommentJson(52, 3, parentId: 40, text: 'My reply')]));
    await tap(tester, find.text('Comments'));

    backend.answerAt('GET', '/v1/feedback/3', feedbackJson(3));
    backend.answerAt(
      'GET',
      '/v1/feedback/3/comments',
      commentPageJson([
        for (var id = 50; id > 40; id--) commentJson(id),
        commentJson(40, replies: [commentJson(51, parentId: 40), commentJson(52, parentId: 40, text: 'My reply', isMine: true)]),
      ]),
    );
    backend.answerAt('GET', _myComments, myPage([myCommentJson(52, 3, parentId: 40, text: 'My reply')]));
    await tap(tester, find.text('My reply'));

    expect(find.byType(FeedbackDetailScreen), findsOneWidget);
    final reply = find.descendant(of: find.byType(FeedbackDetailScreen), matching: find.text('My reply'));
    expect(reply, findsOneWidget);
    final view = tester.getRect(find.byType(FeedbackDetailScreen));
    final rect = tester.getRect(reply);
    expect(rect.top, greaterThanOrEqualTo(view.top));
    expect(rect.bottom, lessThanOrEqualTo(view.bottom));
    // Marked with a bar in the primary colour at its left edge.
    final thread = find.ancestor(of: reply, matching: find.byType(CommentThread));
    expect(tester.widget<CommentThread>(thread).highlightId, 52);
    final bar = find.ancestor(of: reply, matching: find.byWidgetPredicate((w) => w is DecoratedBox && w.key != null));
    final decoration = tester.widget<DecoratedBox>(bar).decoration as BoxDecoration;
    expect((decoration.border! as Border).left.width, CommentThread.highlightWidth);

    // Back on My History, the comments load again.
    final before = commentRequests().length;
    await tap(tester, find.byTooltip('Back').last);
    expect(commentRequests().length, before + 1);
    expect(find.byType(MyCommentCard), findsOneWidget);
  });

  testWidgets('a comment further down loads the next pages until it is found', (tester) async {
    await openMyHistory(tester, comments: myPage([myCommentJson(7, 3, text: 'Way down')]));
    await tap(tester, find.text('Comments'));

    backend.answerAt('GET', '/v1/feedback/3', feedbackJson(3));
    backend.answerAt(
      'GET',
      '/v1/feedback/3/comments',
      commentPageJson([for (var id = 40; id > 20; id--) commentJson(id)], nextCursor: 'p2'),
    );
    backend.answerAt(
      'GET',
      '/v1/feedback/3/comments',
      commentPageJson([for (var id = 20; id > 6; id--) commentJson(id, text: id == 7 ? 'Way down' : null)]),
    );
    backend.answerAt('GET', _myComments, myPage([myCommentJson(7, 3, text: 'Way down')]));
    await tap(tester, find.text('Way down'));

    final pages = backend.requests.where((r) => r.url.path == '/v1/feedback/3/comments').toList();
    expect(pages, hasLength(2));
    expect(pages.last.url.queryParameters['cursor'], 'p2');
    final comment = find.descendant(of: find.byType(FeedbackDetailScreen), matching: find.text('Way down'));
    expect(comment, findsOneWidget);
    final view = tester.getRect(find.byType(FeedbackDetailScreen));
    expect(tester.getRect(comment).bottom, lessThanOrEqualTo(view.bottom));
    expect(tester.getRect(comment).top, greaterThanOrEqualTo(view.top));
  });

  group('5 languages at 320 px, light and dark', () {
    for (final code in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final dark in [false, true]) {
        testWidgets('$code ${dark ? 'dark' : 'light'}: the switch and a long comment card fit', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final l = CommunityLocalizations.forLocale(Locale(code));
          await openMyHistory(
            tester,
            locale: code,
            dark: dark,
            comments: myPage([
              myCommentJson(
                12,
                3,
                text: 'A long comment that wraps over more than one line on a small phone screen',
              ),
            ]),
          );
          expect(find.text(l.historyCommentsTab), findsOneWidget);
          await tap(tester, find.text(l.historyCommentsTab));
          expect(tester.takeException(), isNull);
          expect(find.byType(MyCommentCard), findsOneWidget);
          expect(tester.getSize(find.byType(MyCommentCard)).width, 320 - 32);
        });
      }
    }
  });
}
