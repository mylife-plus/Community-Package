import 'dart:async';
import 'dart:convert';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/new_feedback/presentation/new_feedback_controller.dart';
import 'package:community_package/src/features/new_feedback/presentation/problem_fields.dart';
import 'package:community_package/src/features/new_feedback/presentation/similar_feedback_list.dart';
import 'package:community_package/src/features/privacy/presentation/privacy_notice_sheet.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _tag = 'community_test_new_feedback_similar';
const _config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory');

/// Long enough to search for (15+ characters).
const _text = 'Print receipts over Bluetooth';

Map<String, dynamic> _similarJson(List<Map<String, dynamic>> items) => {'items': items};

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
  });

  List<String> searched() => [
    for (final r in backend.requests)
      if (r.url.path == '/v1/similar') jsonDecode(r.body)['text'] as String,
  ];

  List<String> searchedTypes() => [
    for (final r in backend.requests)
      if (r.url.path == '/v1/similar') jsonDecode(r.body)['type'] as String,
  ];

  group('FeedbackRepository.findSimilar', () {
    test('posts the text and the type, and returns the cards, best first', () async {
      final repository = backend.repository();
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22), feedbackJson(3)]));

      final items = await repository.findSimilar(_text, type: FeedbackType.idea);

      expect(items.map((i) => i.number), [22, 3]);
      final request = backend.requests.single;
      expect(request.method, 'POST');
      expect(jsonDecode(request.body), {'text': _text, 'type': 'idea'});
    });

    test('a response it cannot read becomes an AppError', () async {
      final repository = backend.repository();
      backend.answerAt('POST', '/v1/similar', {'items': 'nope'});

      expect(repository.findSimilar(_text, type: FeedbackType.improvement), throwsA(isA<AppError>()));
    });

    test('a heart on feedback that is in no list still reaches itemStream', () async {
      final repository = backend.repository();
      final item = FeedbackItem.fromJson(feedbackJson(22, reactionCount: 4));
      final published = <FeedbackItem>[];
      final sub = repository.itemStream.listen(published.add);
      addTearDown(sub.cancel);
      backend.answerAt('PUT', '/v1/feedback/22/reaction', feedbackJson(22, reactionCount: 5, reacted: true));

      await repository.setReaction(item, on: true);
      await Future<void>.delayed(Duration.zero);

      expect(published.map((i) => (i.reacted, i.reactionCount)), [(true, 5), (true, 5)]);
    });

    test('a failed heart on such feedback goes back', () async {
      final repository = backend.repository();
      final item = FeedbackItem.fromJson(feedbackJson(22, reactionCount: 4));
      final published = <FeedbackItem>[];
      final sub = repository.itemStream.listen(published.add);
      addTearDown(sub.cancel);
      backend.failAt('PUT', '/v1/feedback/22/reaction');

      await expectLater(repository.setReaction(item, on: true), throwsA(isA<AppError>()));
      await Future<void>.delayed(Duration.zero);

      expect(published.map((i) => (i.reacted, i.reactionCount)), [(true, 5), (false, 4)]);
    });
  });

  group('NewFeedbackController similar search', () {
    late IdentityRepository identity;

    NewFeedbackController start() {
      identity = IdentityRepository(FakeAnonIdSource());
      return Get.put(NewFeedbackController(backend.repository(), identity), tag: _tag);
    }

    tearDown(() {
      Get.delete<NewFeedbackController>(tag: _tag, force: true);
      identity.dispose();
    });

    testWidgets('waits for 15 characters and a 500 ms pause, then searches once', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));

      controller.textController.text = 'fourteen chars';
      await tester.pump(const Duration(seconds: 1));
      expect(searched(), isEmpty);

      controller.textController.text = 'Print receipts';
      await tester.pump(const Duration(milliseconds: 300));
      controller.textController.text = 'Print receipts over';
      await tester.pump(const Duration(milliseconds: 300));
      controller.textController.text = '$_text  ';
      await tester.pump(const Duration(milliseconds: 499));
      expect(searched(), isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      expect(searched(), [_text]);
      expect(controller.similar.map((i) => i.number), [22]);
    });

    testWidgets('counts characters as the user sees them', (tester) async {
      final controller = start()..chooseType(FeedbackType.idea);
      controller.textController.text = '👍' * 14;
      await tester.pump(NewFeedbackController.similarDelay);
      expect(searched(), isEmpty);
      controller.textController.text = '👍' * 15;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(searched(), hasLength(1));
    });

    testWidgets('an older answer arriving last is dropped', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      final slow = Completer<void>();
      backend.answerAtLater('POST', '/v1/similar', slow.future, _similarJson([feedbackJson(1)]));
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(2)]));

      controller.textController.text = 'Scan barcodes faster';
      await tester.pump(NewFeedbackController.similarDelay);
      controller.textController.text = 'Scan barcodes faster please';
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(controller.similar.map((i) => i.number), [2]);

      slow.complete();
      await tester.pump();
      expect(controller.similar.map((i) => i.number), [2]);
    });

    testWidgets('shortening the text clears the list at once, without a request', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));
      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(controller.similar, isNotEmpty);

      controller.textController.text = 'Print';
      expect(controller.similar, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(searched(), hasLength(1));
    });

    testWidgets('a failed search shows no list', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));
      backend.failAt('POST', '/v1/similar', status: 503);

      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      controller.textController.text = '$_text now';
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();

      expect(controller.similar, isEmpty);
    });

    testWidgets('a slow search shows the indicator after 300 ms; a quick one never does', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      final slow = Completer<void>();
      backend.answerAtLater('POST', '/v1/similar', slow.future, _similarJson([feedbackJson(22)]));
      backend.answerAt('POST', '/v1/similar', _similarJson([]));

      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump(const Duration(milliseconds: 299));
      expect(controller.similarSearching, isFalse);
      await tester.pump(const Duration(milliseconds: 1));
      expect(controller.similarSearching, isTrue);

      slow.complete();
      await tester.pump();
      expect(controller.similarSearching, isFalse);
      expect(controller.similar.map((i) => i.number), [22]);

      // The quick answer comes before the indicator would.
      var shown = false;
      void listener() => shown |= controller.similarSearching;
      controller.addListener(listener);
      controller.textController.text = '$_text now';
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump(const Duration(seconds: 1));
      controller.removeListener(listener);
      expect(shown, isFalse);
      expect(controller.noSimilar, isTrue);
    });

    testWidgets('"no similar feedback" only after a search that worked', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      backend.answerAt('POST', '/v1/similar', _similarJson([]));
      backend.failAt('POST', '/v1/similar', status: 503);

      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(controller.noSimilar, isTrue);

      controller.textController.text = '$_text now';
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(controller.noSimilar, isFalse);
      expect(controller.similarSearching, isFalse);
    });

    testWidgets('shortening the text clears the indicator and the empty line', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      final slow = Completer<void>();
      backend.answerAt('POST', '/v1/similar', _similarJson([]));
      backend.answerAtLater('POST', '/v1/similar', slow.future, _similarJson([feedbackJson(22)]));

      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(controller.noSimilar, isTrue);
      controller.textController.text = 'Print';
      expect(controller.noSimilar, isFalse);

      controller.textController.text = '$_text now';
      await tester.pump(NewFeedbackController.similarDelay + NewFeedbackController.similarIndicatorDelay);
      expect(controller.similarSearching, isTrue);
      controller.textController.text = 'Print';
      expect(controller.similarSearching, isFalse);
      slow.complete();
      await tester.pump();
      expect(controller.similar, isEmpty);
    });

    testWidgets('a Problem searches with its description and numbered steps', (tester) async {
      final controller = start()..chooseType(FeedbackType.problem);
      controller.editStep(controller.steps.first.id, 'Open the scanner');
      controller.editStep(controller.steps.last.id, 'Scan a barcode');
      controller.descriptionController.text = 'The app freezes';
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();

      expect(searched(), ['The app freezes\n\n1. Open the scanner\n2. Scan a barcode']);
    });

    testWidgets('switching topic searches with the other fields', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();

      controller.chooseType(FeedbackType.problem);
      await tester.pump(NewFeedbackController.similarDelay);
      expect(searched(), [_text]); // the Problem fields are still empty
      expect(controller.similar, isEmpty);

      controller.chooseType(FeedbackType.idea);
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(searched(), [_text, _text]);
      expect(searchedTypes(), ['improvement', 'idea']);
    });

    // Johannes, round 3: only posts of the type being written.
    testWidgets('the same text under another type searches again, for that type', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));
      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(searchedTypes(), ['improvement']);
      expect(controller.similar.map((i) => i.number), [22]);

      backend.answerAt('POST', '/v1/similar', _similarJson([]));
      controller.chooseType(FeedbackType.idea);
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();
      expect(searchedTypes(), ['improvement', 'idea']);
      expect(controller.similar, isEmpty);
    });

    testWidgets('a heart from any screen updates the card in the list', (tester) async {
      final controller = start()..chooseType(FeedbackType.improvement);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22, reactionCount: 4), feedbackJson(3)]));
      controller.textController.text = _text;
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump();

      backend.answerAt('PUT', '/v1/feedback/22/reaction', feedbackJson(22, reactionCount: 5, reacted: true));
      expect(await controller.toggleReaction(controller.similar.first), isNull);
      await tester.pump();

      expect(controller.similar.map((i) => (i.number, i.reacted, i.reactionCount)), [(22, true, 5), (3, false, 0)]);
    });
  });

  group('New Feedback screen', () {
    late BuildContext hostContext;

    tearDown(CommunityPackage.reset);

    Future<void> open(WidgetTester tester, {bool agreed = false, ThemeData? theme}) async {
      if (agreed) {
        SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
      }
      await CommunityPackage.init(_config);
      CommunityDependencies.register(
        _config, adminTokenStore: MemoryAdminTokenStore(),
        httpClient: backend.client,
        anonIdSource: FakeAnonIdSource(id: agreed ? FakeAnonIdSource.createdId : null),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (c) {
              hostContext = c;
              return const Scaffold();
            },
          ),
        ),
      );
      unawaited(CommunityPackage.openNewFeedback(hostContext));
      await tester.pumpAndSettle();
    }

    Future<void> type(WidgetTester tester, String topic, String text) async {
      await tester.tap(find.text(topic));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pumpAndSettle();
    }

    final heading = find.text('Similar Feedback');

    testWidgets('shows "similar Feedback" and the cards under the form, for every type', (tester) async {
      await open(tester);
      backend.answerAt(
        'POST',
        '/v1/similar',
        _similarJson([feedbackJson(22, type: 'idea'), feedbackJson(3, type: 'problem')]),
      );
      expect(heading, findsNothing);

      await type(tester, 'Improvement', _text);

      expect(heading, findsOneWidget);
      expect(find.text('Feedback 22'), findsOneWidget);
      expect(find.text('Feedback 3'), findsOneWidget);
      // The heading sits under the rules link.
      expect(tester.getTopLeft(heading).dy, greaterThan(tester.getBottomLeft(find.text('Agree to Rules')).dy));
      // The refreshed look: heading at 17, cards 12 under it and 12 apart.
      expect(tester.widget<Text>(heading).style?.fontSize, 17);
      final first = tester.getRect(find.byType(FeedbackCard).first);
      final second = tester.getRect(find.byType(FeedbackCard).at(1));
      expect(first.top - tester.getBottomLeft(heading).dy, 12);
      expect(second.top - first.bottom, 12);
    });

    // Asad's check, 14 Dec: typing more while cards show gave no sign of
    // the new search.
    testWidgets('a slow search over cards shows the line under the heading and dims the cards', (tester) async {
      await open(tester);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22), feedbackJson(3)]));
      final slow = Completer<void>();
      backend.answerAtLater('POST', '/v1/similar', slow.future, _similarJson([feedbackJson(5)]));
      await type(tester, 'Improvement', _text);
      expect(find.byType(FeedbackCard), findsNWidgets(2));
      final looking = find.text('Looking for similar feedback…');
      expect(looking, findsNothing);
      double opacity() => tester
          .widget<AnimatedOpacity>(find.ancestor(of: find.byType(FeedbackCard).first, matching: find.byType(AnimatedOpacity)).first)
          .opacity;
      expect(opacity(), 1);

      await tester.enterText(find.byType(TextField), '$_text and email');
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pump(NewFeedbackController.similarIndicatorDelay);
      await tester.pump(const Duration(milliseconds: 200));
      expect(looking, findsOneWidget);
      expect(find.text('Feedback 22'), findsOneWidget, reason: 'the last cards stay');
      expect(opacity(), SimilarFeedbackList.searchingOpacity);
      expect(tester.getTopLeft(looking).dy, greaterThan(tester.getBottomLeft(heading).dy));
      expect(tester.getTopLeft(find.byType(FeedbackCard).first).dy, greaterThan(tester.getBottomLeft(looking).dy));

      slow.complete();
      await tester.pumpAndSettle();
      expect(looking, findsNothing);
      expect(find.text('Feedback 22'), findsNothing);
      expect(find.text('Feedback 5'), findsOneWidget);
      expect(opacity(), 1);
    });

    testWidgets('sends no anonymous ID before the privacy notice, and one after', (tester) async {
      await open(tester);
      await type(tester, 'Improvement', _text);
      final before = backend.requests.lastWhere((r) => r.url.path == '/v1/similar');
      expect(before.headers.containsKey('X-Anon-Id'), isFalse);

      await CommunityDependencies.identityRepository.agreeToPrivacy();
      await tester.enterText(find.byType(TextField), '$_text again');
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pumpAndSettle();
      final after = backend.requests.lastWhere((r) => r.url.path == '/v1/similar');
      expect(after.headers['X-Anon-Id'], FakeAnonIdSource.createdId);
    });

    testWidgets('tapping a card opens its detail on top; back returns to the filled form', (tester) async {
      await open(tester, agreed: true);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));
      await type(tester, 'Improvement', _text);
      backend.answerAt('GET', '/v1/feedback/22', feedbackJson(22));
      backend.answerAt('GET', '/v1/feedback/22/comments', {'items': <Object>[], 'nextCursor': null});

      await tester.tap(find.text('Feedback 22'));
      await tester.pumpAndSettle();
      expect(find.byType(FeedbackDetailScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text(_text), findsOneWidget);
      expect(heading, findsOneWidget);
    });

    testWidgets('coming back from a card does not focus the field or open the keyboard again', (tester) async {
      await open(tester, agreed: true);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));
      await type(tester, 'Improvement', _text);
      EditableTextState field() => tester.state<EditableTextState>(find.byType(EditableText));
      expect(field().widget.focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      backend.answerAt('GET', '/v1/feedback/22', feedbackJson(22));
      backend.answerAt('GET', '/v1/feedback/22/comments', {'items': <Object>[], 'nextCursor': null});

      await tester.tap(find.text('Feedback 22'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(field().widget.focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('a heart asks for the privacy notice first, then hearts the card', (tester) async {
      await open(tester);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22, reactionCount: 4)]));
      await type(tester, 'Improvement', _text);
      final heart = find.descendant(of: find.byType(SimilarFeedbackList), matching: find.text('❤️ 4', findRichText: true));

      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyNoticeSheet), findsOneWidget);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(backend.requests.where((r) => r.method == 'PUT'), isEmpty);

      backend.answerAt('PUT', '/v1/feedback/22/reaction', feedbackJson(22, reactionCount: 5, reacted: true));
      await tester.tap(heart);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agree'));
      await tester.pumpAndSettle();

      final put = backend.requests.singleWhere((r) => r.method == 'PUT');
      expect(put.headers['X-Anon-Id'], FakeAnonIdSource.createdId);
      expect(find.descendant(of: find.byType(SimilarFeedbackList), matching: find.text('❤️ 5', findRichText: true)), findsOneWidget);
    });

    testWidgets('a failed heart shows a message and goes back', (tester) async {
      await open(tester, agreed: true);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22, reactionCount: 4)]));
      await type(tester, 'Improvement', _text);
      backend.failAt('PUT', '/v1/feedback/22/reaction', status: 429, code: 'rate_limited');

      await tester.tap(find.descendant(of: find.byType(SimilarFeedbackList), matching: find.text('❤️ 4', findRichText: true)));
      await tester.pumpAndSettle();

      expect(find.descendant(of: find.byType(SimilarFeedbackList), matching: find.text('❤️ 4', findRichText: true)), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    // Johannes, M2 test: no similar feedback while typing. It was found,
    // but the list sat below the Problem fields and the keyboard.
    testWidgets('a list out of view shows "2 similar feedback" over Submit, which scrolls to it', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, agreed: true);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22), feedbackJson(3)]));

      await tester.tap(find.text('Problem'));
      await tester.pumpAndSettle();
      final jump = find.text('2 similar feedback');
      expect(jump, findsNothing);
      await tester.enterText(find.byType(TextField).first, _text);
      await tester.pump(NewFeedbackController.similarDelay);
      await tester.pumpAndSettle();

      expect(jump, findsOneWidget);
      final submit = tester.getRect(find.text('Submit'));
      expect(tester.getRect(jump).bottom, lessThan(submit.top));
      expect(tester.getSize(find.byType(SimilarFeedbackJump)).height, greaterThanOrEqualTo(48));

      await tester.tap(jump);
      await tester.pumpAndSettle();
      expect(tester.getRect(heading).bottom, lessThan(submit.top));
      expect(jump, findsNothing);

      // Scrolling back up shows it again.
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(jump, findsOneWidget);
    });

    testWidgets('no jump button while the list is in view', (tester) async {
      await open(tester, agreed: true);
      backend.answerAt('POST', '/v1/similar', _similarJson([feedbackJson(22)]));
      await type(tester, 'Improvement', _text);
      expect(heading, findsOneWidget);
      expect(find.text('1 similar feedback'), findsNothing);
    });

    for (final (name, theme) in [('light', ThemeData.light()), ('dark', ThemeData.dark())]) {
      testWidgets('lays out on a small phone in $name mode, with a Problem match', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await open(tester, agreed: true, theme: theme);
        backend.answerAt(
          'POST',
          '/v1/similar',
          _similarJson([
            {
              ...feedbackJson(21, type: 'problem', status: 'in_progress', reactionCount: 5, commentCount: 1),
              'costCents': 5000,
              'screenPath': 'Inventory > Sell Item',
              'steps': ['Click plus button', 'Add new item'],
              'text': '1. Click plus button\n2. Add new item',
              'osVersion': 'iOS 17.4.1',
              'appVersion': '3.2.0',
              'deviceModel': 'iPhone 15 Pro',
            },
            feedbackJson(2, type: 'improvement', status: 'in_progress'),
          ]),
        );

        await tester.tap(find.text('Problem'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(of: find.byType(ProblemStepField).first, matching: find.byType(TextField)),
          'Click the plus button',
        );
        await tester.pump(NewFeedbackController.similarDelay);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(heading, findsOneWidget);
        expect(find.textContaining('Sell Item', findRichText: true), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
