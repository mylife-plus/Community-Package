import 'dart:async';
import 'dart:convert';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/widgets/blocked_popup.dart';
import 'package:community_package/src/core/widgets/feedback_type_picker.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/feedback_list/presentation/feedback_list_screen.dart';
import 'package:community_package/src/features/new_feedback/presentation/new_feedback_screen.dart';
import 'package:community_package/src/features/privacy/presentation/privacy_notice_sheet.dart';
import 'package:community_package/src/features/privacy/presentation/rules_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory');

void main() {
  late FakeBackend backend;
  late BuildContext hostContext;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
  });
  tearDown(CommunityPackage.reset);

  // skipOffstage: false also counts a screen hidden under another one.
  final formScreens = find.byType(NewFeedbackScreen, skipOffstage: false);
  final listScreens = find.byType(FeedbackListScreen, skipOffstage: false);
  final submit = find.byTooltip('submit');
  final cancel = find.byTooltip('cancel');
  final notice = find.byType(PrivacyNoticeSheet);
  final rules = find.byType(RulesSheet);

  /// The host app. [agreed] starts with a user who already agreed to the
  /// privacy notice and the rules.
  Future<void> host(WidgetTester tester, {bool agreed = false, ThemeData? theme}) async {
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
  }

  /// Settings → "Give feedback".
  Future<void> openFromSettings(WidgetTester tester, {bool agreed = false, ThemeData? theme}) async {
    await host(tester, agreed: agreed, theme: theme);
    unawaited(CommunityPackage.openNewFeedback(hostContext));
    await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(WidgetTester tester, {String topic = 'Improvement', String text = 'Totals'}) async {
    await tapAndSettle(tester, find.text(topic));
    await tester.enterText(find.byType(TextField), text);
    // Settle: the back handler learns about the typed text a frame later.
    await tester.pumpAndSettle();
  }

  bool submitEnabled(WidgetTester tester) =>
      tester.widget<InkWell>(find.descendant(of: submit, matching: find.byType(InkWell))).onTap != null;

  testWidgets('openNewFeedback before init fails with a clear error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            hostContext = c;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(() => CommunityPackage.openNewFeedback(hostContext), throwsStateError);
  });

  testWidgets('opens one New Feedback screen with the topic list open', (tester) async {
    await openFromSettings(tester);

    expect(formScreens, findsOneWidget);
    expect(listScreens, findsNothing);
    expect(find.text('new Feedback'), findsOneWidget);
    // The closed pill stays laid out under the list, hidden and untappable.
    expect(find.text('Choose Topic').hitTestable(), findsOneWidget);
    expect(find.text('Improvement'), findsOneWidget);
    expect(find.text('Problem'), findsOneWidget);
    expect(find.text('Idea'), findsOneWidget);
    expect(find.text('Your improvement idea...'), findsOneWidget);
    expect(find.text('agree to Rules'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  // Settings-1 and -2, at 390 px in dark mode.
  testWidgets('the menu, pill, field, rules link and buttons match Figma', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openFromSettings(tester, theme: ThemeData.dark());

    final menu = find.byType(FeedbackTypeMenu);
    final menuShape = tester.widget<Material>(find.descendant(of: menu, matching: find.byType(Material)).first).shape!
        as RoundedRectangleBorder;
    expect(
      menuShape.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(10), bottom: Radius.circular(9)),
    );
    expect(tester.getSize(find.ancestor(of: find.text('Idea'), matching: find.byType(Container)).first).height, 43);

    await tapAndSettle(tester, find.text('Improvement'));
    final titleCentre = tester.getCenter(find.text('new Feedback')).dy;
    final pill = tester.getRect(find.byType(FeedbackTypePill));
    final field = tester.getRect(find.byType(TextField));
    expect(pill.top - titleCentre, 46.5);
    expect(pill.height, 43);
    expect(field.top - pill.bottom, 37);
    expect((field.left, field.width), (11.0, 368.0));

    final link = find.text('agree to Rules');
    expect(tester.getTopLeft(link).dy - field.bottom, 33);
    final linkStyle = tester.widget<TextButton>(find.ancestor(of: link, matching: find.byType(TextButton))).style!;
    expect(linkStyle.textStyle!.resolve({})!.fontWeight, FontWeight.w700);
    expect(linkStyle.foregroundColor!.resolve({}), const Color(0xFFFF0000));

    final cancelBox = tester.getRect(cancel);
    expect(tester.getRect(submit).left - cancelBox.right, 80);
    expect(cancelBox.size, const Size(61, 59));
    final button = tester.widget<DecoratedBox>(find.descendant(of: cancel, matching: find.byType(DecoratedBox)).first);
    final decoration = button.decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(11));
    expect(decoration.boxShadow, [const BoxShadow(color: Color(0x40000000), offset: Offset(0, 4), blurRadius: 4)]);
  });

  testWidgets('a topic closes the list and sets the prompt', (tester) async {
    await openFromSettings(tester);

    await tapAndSettle(tester, find.text('Improvement'));
    expect(find.text('Choose Topic'), findsNothing);
    expect(find.text('What do you want to improve?'), findsOneWidget);

    await tapAndSettle(tester, find.text('Improvement')); // the pill opens the list again
    await tapAndSettle(tester, find.text('Idea'));
    expect(find.text("What's your idea?"), findsOneWidget);
  });

  testWidgets('tapping beside the list closes it without a topic', (tester) async {
    await openFromSettings(tester);

    await tester.tapAt(const Offset(20, 500));
    await tester.pumpAndSettle();

    expect(find.text('Improvement'), findsNothing);
    expect(find.text('Choose Topic'), findsOneWidget); // the closed pill
  });

  testWidgets('✓ works only with a topic and text', (tester) async {
    await openFromSettings(tester);
    expect(submitEnabled(tester), isFalse);

    await tapAndSettle(tester, find.text('Idea'));
    expect(submitEnabled(tester), isFalse);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(submitEnabled(tester), isFalse);
    await tester.enterText(find.byType(TextField), 'Dark icon');
    await tester.pump();
    expect(submitEnabled(tester), isTrue);
  });

  testWidgets('from Settings, a new user agrees, posts, and lands on the list', (tester) async {
    await openFromSettings(tester);
    await fillForm(tester, text: '  Totals per shelf ');
    backend.answer(feedbackJson(26, type: 'improvement'), status: 201);
    backend.answer(pageJson([26, 25])); // the list, loaded after the post
    backend.answer(pageJson([26, 25])); // its revalidation when the list opens

    await tapAndSettle(tester, submit);
    expect(notice, findsOneWidget);
    await tapAndSettle(tester, find.text('agree'));
    expect(rules, findsOneWidget);
    await tapAndSettle(tester, find.text('agree'));

    // Typing searched similar feedback before the user agreed: no ID sent.
    final search = backend.requests.firstWhere((r) => r.url.path == '/v1/similar');
    expect(search.headers.containsKey('X-Anon-Id'), isFalse);
    final post = backend.requests.firstWhere((r) => r.url.path == '/v1/feedback');
    expect(post.method, 'POST');
    expect(post.headers['X-Anon-Id'], FakeAnonIdSource.createdId);
    expect(jsonDecode(post.body), {'type': 'improvement', 'text': 'Totals per shelf'});
    expect(find.text('Thanks! Posted as #26'), findsOneWidget);
    expect(formScreens, findsNothing);
    expect(listScreens, findsOneWidget);
    expect(find.text('Feedback 26'), findsOneWidget);
  });

  testWidgets('from the list +, a post returns to that list with the post on top', (tester) async {
    await host(tester, agreed: true);
    backend.answer(pageJson([5, 4]));
    unawaited(CommunityPackage.openCommunity(hostContext));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('all Feedback'));

    await tapAndSettle(tester, find.byTooltip('new Feedback'));
    expect(formScreens, findsOneWidget);
    await fillForm(tester, topic: 'Idea', text: 'Dark icon');
    backend.answer(feedbackJson(6), status: 201);
    await tapAndSettle(tester, submit);

    expect(notice, findsNothing);
    expect(rules, findsNothing);
    expect(formScreens, findsNothing);
    expect(listScreens, findsOneWidget);
    expect(find.text('Thanks! Posted as #6'), findsOneWidget);
    final cards = tester.widgetList<Text>(find.textContaining('Feedback ')).map((t) => t.data);
    expect(cards.first, 'Feedback 6');
    // The unread dots are asked for apart from the list.
    final listAndPost = backend.requests.where((r) => r.url.path != '/v1/me/unread');
    expect(listAndPost.map((r) => r.method), ['GET', 'POST']);
  });

  testWidgets('a blocking loading dialog shows while the post is sent', (tester) async {
    await openFromSettings(tester, agreed: true);
    await fillForm(tester);
    final answer = Completer<void>();
    backend.answerLater(answer.future, feedbackJson(26), status: 201);
    backend.answer(pageJson([26]));
    backend.answer(pageJson([26]));

    await tester.tap(submit);
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    answer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(listScreens, findsOneWidget);
  });

  testWidgets('a failed post keeps the form and says why', (tester) async {
    await openFromSettings(tester, agreed: true);
    await fillForm(tester, text: 'Totals');
    backend.fail(status: 429, code: 'rate_limited');

    await tapAndSettle(tester, submit);

    expect(find.text('Too many posts. Try again soon.'), findsOneWidget);
    expect(formScreens, findsOneWidget);
    expect(find.text('Totals'), findsOneWidget);
    expect(submitEnabled(tester), isTrue);
  });

  testWidgets('a blocked user sees why in a popup, and the form stays', (tester) async {
    await openFromSettings(tester, agreed: true);
    await fillForm(tester, text: 'Totals');
    backend.fail(
      status: 403,
      code: 'blocked',
      details: {
        'reason': 'unrelated',
        'until': '2026-11-17T09:30:00.000Z',
        'targetType': 'feedback',
        'targetText': 'Buy my stuff',
        'feedbackNumber': 7,
      },
    );

    await tapAndSettle(tester, submit);

    expect(find.byType(BlockedPopup), findsOneWidget);
    expect(find.text('Unrelated content'), findsOneWidget);
    expect(find.text('Your feedback #7'), findsOneWidget);
    expect(find.text('Buy my stuff'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tapAndSettle(tester, find.text('Close'));
    expect(formScreens, findsOneWidget);
    expect(find.text('Totals'), findsOneWidget);
    expect(submitEnabled(tester), isTrue);
  });

  testWidgets('the text stops at 100 characters', (tester) async {
    await openFromSettings(tester, agreed: true);
    await fillForm(tester, text: 'a' * 150);

    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, hasLength(100));
    expect(find.text('100 / 100'), findsOneWidget);
  });

  testWidgets('a text the backend finds too long says the limit', (tester) async {
    await openFromSettings(tester, agreed: true);
    await fillForm(tester, text: 'Totals');
    backend.fail(status: 400, code: 'bad_request', details: {'field': 'text', 'maxLength': 100});

    await tapAndSettle(tester, submit);

    expect(find.text('Too long. Use at most 100 characters.'), findsOneWidget);
    expect(formScreens, findsOneWidget);
  });

  // The bottom inset of an iPhone with a home indicator, and none.
  for (final inset in [0.0, 34.0]) {
    testWidgets('a failure message floats above ✗ and ✓ (bottom inset $inset)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding(bottom: inset);
      tester.view.viewPadding = FakeViewPadding(bottom: inset);
      addTearDown(tester.view.reset);
      await openFromSettings(tester, agreed: true);
      await fillForm(tester);
      backend.fail(status: 429, code: 'rate_limited');

      await tapAndSettle(tester, submit);

      final box = tester.getRect(
        find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first,
      );
      expect(box.bottom, lessThanOrEqualTo(tester.getRect(submit).top));
      expect(box.bottom, lessThanOrEqualTo(tester.getRect(cancel).top));
      // Close above them, not halfway up the screen.
      expect(box.bottom, greaterThan(tester.getRect(submit).top - 20));
    });
  }

  testWidgets('the "Posted" message on the list floats 16 from the sides, radius 12, no extra lift', (tester) async {
    await openFromSettings(tester, agreed: true);
    await fillForm(tester);
    backend.answer(feedbackJson(26), status: 201);
    backend.answer(pageJson([26]));
    backend.answer(pageJson([26]));

    await tapAndSettle(tester, submit);

    expect(listScreens, findsOneWidget);
    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.behavior, SnackBarBehavior.floating);
    expect(snackBar.margin, const EdgeInsets.fromLTRB(16, 0, 16, 12));
    expect(snackBar.shape, RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));
    final box = tester.getRect(find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first);
    final screen = tester.getRect(find.byType(Scaffold).last);
    expect(box.left - screen.left, 16);
    expect(screen.right - box.right, 16);
    expect(tester.widget<Text>(find.text('Thanks! Posted as #26')).style?.fontSize, 15);
  });

  for (final brightness in Brightness.values) {
    testWidgets('messages use the inverse surface, whatever the host snackbar theme ($brightness)', (
      tester,
    ) async {
      final colors = ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: brightness);
      // A host snackbar close to its cards, as in Inventory's dark theme.
      final theme = ThemeData(
        colorScheme: colors,
        snackBarTheme: SnackBarThemeData(backgroundColor: colors.surfaceContainerHigh),
      );
      await openFromSettings(tester, agreed: true, theme: theme);
      await fillForm(tester);
      backend.answer(feedbackJson(26), status: 201);
      backend.answer(pageJson([26]));
      backend.answer(pageJson([26]));

      await tapAndSettle(tester, submit);

      expect(tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor, colors.inverseSurface);
      expect(tester.widget<Text>(find.text('Thanks! Posted as #26')).style?.color, colors.onInverseSurface);
    });
  }

  testWidgets('declining the privacy notice sends nothing and unlocks the form', (tester) async {
    await openFromSettings(tester);
    await fillForm(tester);

    await tapAndSettle(tester, submit);
    await tapAndSettle(tester, find.text('decline'));

    expect(backend.requests, isEmpty);
    expect(formScreens, findsOneWidget);
    expect(submitEnabled(tester), isTrue);
  });

  testWidgets('"agree to Rules" asks once, then becomes a Rules link', (tester) async {
    await openFromSettings(tester);
    await tapAndSettle(tester, find.text('Idea'));

    await tapAndSettle(tester, find.text('agree to Rules'));
    expect(rules, findsOneWidget);
    await tapAndSettle(tester, find.text('agree'));

    expect(find.text('agree to Rules'), findsNothing);
    await tapAndSettle(tester, find.text('Rules'));
    expect(rules, findsOneWidget);
    expect(find.text('agree'), findsNothing);
    await tapAndSettle(tester, find.text('close'));
    expect(rules, findsNothing);
  });

  group('leaving', () {
    testWidgets('✗ with no text closes without asking', (tester) async {
      await openFromSettings(tester);
      await tapAndSettle(tester, find.text('Idea'));

      await tapAndSettle(tester, cancel);

      expect(formScreens, findsNothing);
    });

    testWidgets('✗ with text asks; keep editing stays, discard leaves', (tester) async {
      await openFromSettings(tester);
      await fillForm(tester);

      await tapAndSettle(tester, cancel);
      expect(find.text('Discard this feedback?'), findsOneWidget);
      await tapAndSettle(tester, find.text('Keep editing'));
      expect(formScreens, findsOneWidget);
      expect(find.text('Totals'), findsOneWidget);

      await tapAndSettle(tester, cancel);
      await tapAndSettle(tester, find.text('Discard'));
      expect(formScreens, findsNothing);
    });

    testWidgets('the back arrow with text asks too', (tester) async {
      await openFromSettings(tester);
      await fillForm(tester);

      await tapAndSettle(tester, find.byTooltip('Back'));

      expect(find.text('Discard this feedback?'), findsOneWidget);
    });

    testWidgets('system back with text asks, also as the first screen', (tester) async {
      await openFromSettings(tester);
      await fillForm(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Discard this feedback?'), findsOneWidget);
      expect(formScreens, findsOneWidget);
    });

    testWidgets('system back without text closes the flow', (tester) async {
      await openFromSettings(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(formScreens, findsNothing);
    });
  });

  for (final (name, theme) in [('light', ThemeData.light()), ('dark', ThemeData.dark())]) {
    testWidgets('lays out without overflow on a small phone in $name mode', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await host(tester, theme: theme);
      unawaited(CommunityPackage.openNewFeedback(hostContext));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await fillForm(tester, text: 'A long line of feedback. ' * 30);
      expect(tester.takeException(), isNull);
    });
  }
}
