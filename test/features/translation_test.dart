import 'package:community_package/src/core/api/translation_retry.dart';
import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/core/widgets/translation_toggle.dart';
import 'package:community_package/src/data/repositories/costs_tips_repository.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_comment_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/feedback_list/presentation/feedback_list_controller.dart';
import 'package:community_package/src/features/feedback_list/presentation/feedback_list_screen.dart';
import 'package:community_package/src/features/privacy/presentation/post_gate.dart';
import 'package:community_package/src/core/cache/prefs_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _item = '/v1/feedback/3';
const _comments = '/v1/feedback/3/comments';

/// Feedback #3, written in German, as an English reader gets it.
Map<String, dynamic> _germanIdea({bool translated = true, bool pending = false, bool isMine = false}) => {
  ...feedbackJson(3, isMine: isMine),
  'lang': 'de',
  'text': 'Regale nach Farbe sortieren',
  'translation': translated ? {'text': 'Sort shelves by colour', 'description': null, 'steps': null} : null,
  'translationPending': pending,
};

Map<String, dynamic> _germanComment(
  int id, {
  required String text,
  String? translated,
  bool pending = false,
  bool isMine = false,
  int? parentId,
  List<Map<String, dynamic>> replies = const [],
}) => {
  ...commentJson(id, text: text, isMine: isMine, parentId: parentId, replies: replies),
  'lang': 'de',
  'translatedText': translated,
  'translationPending': pending,
};

/// A widget whose own Semantics carries [label], such as a replies chip.
Finder _semantics(String label) =>
    find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == label);

void main() {
  late FakeBackend backend;
  final en = CommunityLocalizations.forLocale(const Locale('en'));

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend();
  });

  Future<void> openDetail(
    WidgetTester tester, {
    required Map<String, dynamic> item,
    List<Map<String, dynamic>> comments = const [],
    Locale locale = const Locale('en'),
    bool dark = true,
  }) async {
    backend.answerAt('GET', _item, item);
    backend.answerAt('GET', _comments, commentPageJson(comments));
    final feedback = backend.repository();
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
        home: FeedbackDetailScreen(
          number: 3,
          createController: () => FeedbackDetailController(
            number: 3,
            feedback: feedback,
            comments: backend.commentRepository(feedback),
            admin: backend.admin,
          ),
          postGate: PostGate(identity: IdentityRepository(FakeAnonIdSource(id: FakeAnonIdSource.createdId))),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  int requestsTo(String path) => backend.requests.where((r) => r.method == 'GET' && r.url.path == path).length;

  Finder inCard(Finder finder) => find.descendant(of: find.byType(FeedbackCard), matching: finder);

  testWidgets('list cards show the translation, without a "Show original" link', (tester) async {
    backend.answer({
      'items': [_germanIdea(), feedbackJson(2)],
      'nextCursor': null,
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: FeedbackListScreen(createController: () => FeedbackListController(backend.repository())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sort shelves by colour'), findsOneWidget);
    expect(find.text('Regale nach Farbe sortieren'), findsNothing);
    expect(find.byType(TranslationToggle), findsNothing);
  });

  group('detail card', () {
    testWidgets('"Show original" switches to the text as written and back', (tester) async {
      await openDetail(tester, item: _germanIdea());

      expect(inCard(find.text('Sort shelves by colour')), findsOneWidget);
      expect(inCard(find.text(en.showOriginal)), findsOneWidget);

      await tapAndSettle(tester, inCard(find.text(en.showOriginal)));
      expect(inCard(find.text('Regale nach Farbe sortieren')), findsOneWidget);
      expect(inCard(find.text('Sort shelves by colour')), findsNothing);
      expect(inCard(find.text(en.showTranslation)), findsOneWidget);

      await tapAndSettle(tester, inCard(find.text(en.showTranslation)));
      expect(inCard(find.text('Sort shelves by colour')), findsOneWidget);
    });

    testWidgets('has no link without a translation', (tester) async {
      await openDetail(tester, item: _germanIdea(translated: false));

      expect(inCard(find.text('Regale nach Farbe sortieren')), findsOneWidget);
      expect(find.byType(TranslationToggle), findsNothing);
    });

    testWidgets('the link has a 44 px tap area', (tester) async {
      await openDetail(tester, item: _germanIdea());

      expect(tester.getSize(find.byType(TranslationToggle)).height, greaterThanOrEqualTo(44));
    });

    testWidgets('a Problem shows its description and steps translated, the screen path as before', (tester) async {
      await openDetail(
        tester,
        item: {
          ...feedbackJson(3, type: 'problem'),
          'lang': 'de',
          'text': 'App stürzt ab\n\n1. Plus tippen',
          'description': 'App stürzt ab',
          'steps': ['Plus tippen'],
          'screenPath': 'Inventory > Sell Item',
          'translation': {
            'text': 'App crashes\n\n1. Tap plus',
            'description': 'App crashes',
            'steps': ['Tap plus'],
          },
        },
      );

      expect(inCard(find.text('App crashes')), findsOneWidget);
      expect(inCard(find.textContaining('Tap plus', findRichText: true)), findsOneWidget);
      expect(inCard(find.textContaining('Inventory → Sell Item', findRichText: true)), findsOneWidget);

      await tapAndSettle(tester, inCard(find.text(en.showOriginal)));
      expect(inCard(find.text('App stürzt ab')), findsOneWidget);
      expect(inCard(find.textContaining('Plus tippen', findRichText: true)), findsOneWidget);
    });

    testWidgets('Edit Feedback starts from the text as written', (tester) async {
      await openDetail(tester, item: _germanIdea(isMine: true));

      await tapAndSettle(tester, find.byTooltip(en.editFeedback));
      final field = find.descendant(of: find.byType(EditFeedbackSheet), matching: find.byType(TextField));
      expect(tester.widget<TextField>(field.first).controller!.text, 'Regale nach Farbe sortieren');
    });
  });

  group('comments', () {
    List<Map<String, dynamic>> thread() => [
      _germanComment(
        2,
        text: 'Gute Idee',
        translated: 'Good idea',
        isMine: true,
        replies: [
          _germanComment(5, parentId: 2, text: 'Ich auch', translated: 'Me too'),
          {...commentJson(6, parentId: 2, text: 'Same here')},
        ],
      ),
    ];

    testWidgets('comments and replies show translated, each with its own link', (tester) async {
      await openDetail(tester, item: feedbackJson(3), comments: thread());
      await tapAndSettle(tester, _semantics(en.showReplies(2)));

      expect(find.text('Good idea'), findsOneWidget);
      expect(find.text('Me too'), findsOneWidget);
      expect(find.text('Same here'), findsOneWidget);
      // The English reply needs none; the card has no translation.
      expect(find.text(en.showOriginal), findsNWidgets(2));

      await tapAndSettle(tester, find.text(en.showOriginal).last);
      expect(find.text('Ich auch'), findsOneWidget);
      expect(find.text('Good idea'), findsOneWidget);
      expect(find.text(en.showTranslation), findsOneWidget);
    });

    testWidgets('Edit Comment starts from the text as written', (tester) async {
      await openDetail(tester, item: feedbackJson(3), comments: thread());

      await tapAndSettle(tester, find.byTooltip(en.editComment).first);
      final field = find.descendant(of: find.byType(EditCommentSheet), matching: find.byType(TextField));
      expect(tester.widget<TextField>(field).controller!.text, 'Gute Idee');
    });
  });

  group('translations still on their way', () {
    testWidgets('the card shows the original, then the translation after one quiet reload', (tester) async {
      await openDetail(tester, item: _germanIdea(translated: false, pending: true));
      expect(inCard(find.text('Regale nach Farbe sortieren')), findsOneWidget);
      expect(requestsTo(_item), 1);

      backend.answerAt('GET', _item, _germanIdea());
      await tester.pump(TranslationRetry.delay);
      await tester.pumpAndSettle();

      expect(requestsTo(_item), 2);
      expect(inCard(find.text('Sort shelves by colour')), findsOneWidget);
    });

    testWidgets('reloads only once, even if the reload is still pending', (tester) async {
      await openDetail(tester, item: _germanIdea(translated: false, pending: true));

      backend.answerAt('GET', _item, _germanIdea(translated: false, pending: true));
      await tester.pump(TranslationRetry.delay);
      await tester.pumpAndSettle();
      await tester.pump(TranslationRetry.delay * 3);
      await tester.pumpAndSettle();

      expect(requestsTo(_item), 2);
      expect(inCard(find.text('Regale nach Farbe sortieren')), findsOneWidget);
    });

    testWidgets('does not reload when nothing is pending', (tester) async {
      await openDetail(tester, item: _germanIdea(), comments: [commentJson(1)]);
      await tester.pump(TranslationRetry.delay * 2);
      await tester.pumpAndSettle();

      expect(requestsTo(_item), 1);
      expect(requestsTo(_comments), 1);
    });

    testWidgets('comments reload once and show the translation', (tester) async {
      await openDetail(
        tester,
        item: feedbackJson(3),
        comments: [_germanComment(2, text: 'Gute Idee', pending: true)],
      );
      expect(find.text('Gute Idee'), findsOneWidget);

      backend.answerAt('GET', _comments, commentPageJson([_germanComment(2, text: 'Gute Idee', translated: 'Good idea')]));
      await tester.pump(TranslationRetry.delay);
      await tester.pumpAndSettle();

      expect(requestsTo(_comments), 2);
      expect(find.text('Good idea'), findsOneWidget);
    });

    testWidgets('a reply still pending reloads its thread', (tester) async {
      Map<String, dynamic> withReply({required bool done}) => _germanComment(
        2,
        text: 'Gute Idee',
        translated: 'Good idea',
        replies: [_germanComment(5, parentId: 2, text: 'Ich auch', translated: done ? 'Me too' : null, pending: !done)],
      );
      await openDetail(tester, item: feedbackJson(3), comments: [withReply(done: false)]);

      backend.answerAt('GET', _comments, commentPageJson([withReply(done: true)]));
      await tester.pump(TranslationRetry.delay);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, _semantics(en.showReplies(1)));

      expect(find.text('Me too'), findsOneWidget);
    });

    testWidgets('the Costs tab reloads once for a card still being translated', (tester) async {
      final repository = CostsTipsRepository(backend.api, PrefsCache(), backend.repository());
      addTearDown(repository.dispose);
      Map<String, dynamic> costs({required bool done}) => {
        'totalCents': 500,
        'items': [
          {..._germanIdea(translated: done, pending: !done), 'costCents': 500},
        ],
        'manual': <Object>[],
      };
      backend.answerAt('GET', '/v1/costs', costs(done: false));
      backend.answerAt('GET', '/v1/costs', costs(done: true));

      final first = await repository.getCosts();
      expect(first.items.single.translation, isNull);
      final next = repository.costsStream.first;
      await tester.pump(TranslationRetry.delay);

      expect((await next).items.single.translation?.text, 'Sort shelves by colour');
      expect(requestsTo('/v1/costs'), 2);
    });
  });

  group('5 languages at 320 px, light and dark', () {
    for (final code in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final dark in [false, true]) {
        testWidgets('$code ${dark ? 'dark' : 'light'}: card and comment links fit', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final l = CommunityLocalizations.forLocale(Locale(code));
          // Written in a language other than the reader's.
          final other = code == 'en' ? 'de' : 'en';
          await openDetail(
            tester,
            locale: Locale(code),
            dark: dark,
            item: {..._germanIdea(), 'lang': other, 'costCents': 12000, 'commentCount': 12, 'reactionCount': 10},
            comments: [
              {..._germanComment(2, text: 'Gute Idee', translated: 'Good idea'), 'lang': other},
            ],
          );

          expect(find.text(l.showOriginal), findsNWidgets(2));
          expect(tester.takeException(), isNull);
          await tapAndSettle(tester, find.text(l.showOriginal).first);
          expect(find.text(l.showTranslation), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
