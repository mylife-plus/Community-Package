import 'dart:convert';

import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/admin/presentation/admin_gate.dart';
import 'package:community_package/src/features/admin/presentation/admin_login_popup.dart';
import 'package:community_package/src/features/community_home/presentation/community_home_controller.dart';
import 'package:community_package/src/features/community_home/presentation/community_home_screen.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/feedback_detail/presentation/timeline_sheet.dart';
import 'package:community_package/src/features/privacy/presentation/post_gate.dart';
import 'package:community_package/src/features/privacy/presentation/privacy_notice_sheet.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _item = '/v1/feedback/3';
const _comments = '/v1/feedback/3/comments';
const _admin = '/v1/admin/feedback/3';

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend();
  });

  final pencil = find.byTooltip('Edit feedback');
  final timelineButton = find.byTooltip('Timeline');
  final githubButton = find.byTooltip('Open GitHub issue');

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('cost and link input', () {
    test('parses amounts with a dot or a comma, up to 2 decimals', () {
      expect(parseCostCents(''), (valid: true, cents: null));
      expect(parseCostCents(' 50 '), (valid: true, cents: 5000));
      expect(parseCostCents('49.99'), (valid: true, cents: 4999));
      expect(parseCostCents('49,9'), (valid: true, cents: 4990));
      expect(parseCostCents('0'), (valid: true, cents: 0));
      expect(parseCostCents('1000000'), (valid: true, cents: maxCostCents));
      for (final bad in ['1000000.01', '1.234', '1,2,3', '-5', '.5', 'abc', '5 \$']) {
        expect(parseCostCents(bad).valid, isFalse, reason: bad);
      }
    });

    test('accepts https github.com links only', () {
      expect(isGithubUrl('https://github.com/acme/app/issues/9'), isTrue);
      expect(isGithubUrl(' https://github.com/acme '), isTrue);
      for (final bad in [
        'http://github.com/acme',
        'https://github.com/',
        'https://github.com.evil.example/acme',
        'https://gitlab.com/acme',
        'github.com/acme',
        'https://github.com/acme app',
        'https://github.com/${'a' * 300}',
      ]) {
        expect(isGithubUrl(bad), isFalse, reason: bad);
      }
    });
  });

  group('login from the Community App title', () {
    Widget home() => MaterialApp(
      theme: ThemeData.dark(),
      home: CommunityHomeScreen(
        adminGate: AdminGate(admin: backend.admin),
        createController: () => CommunityHomeController(backend.me(anonId: null)),
      ),
    );

    Future<void> longPressTitle(WidgetTester tester) async {
      await tester.longPress(find.text('Community App'));
      await tester.pumpAndSettle();
    }

    testWidgets('a wrong login says so; the right one signs in', (tester) async {
      await tester.pumpWidget(home());
      await longPressTitle(tester);
      expect(find.byType(AdminLoginPopup), findsOneWidget);
      expect(find.text('Admin login'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Email'), 'admin@example.com');
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'wrong');
      await tester.pump();
      backend.failAt('POST', '/v1/admin/login', status: 401, code: 'unauthorized');
      await tapAndSettle(tester, find.text('Log in'));
      expect(find.text('Wrong email or password.'), findsOneWidget);
      expect(backend.admin.isAdmin, isFalse);

      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'right');
      await tester.pump();
      backend.answerAt('POST', '/v1/admin/login', {'token': 'tok'});
      await tapAndSettle(tester, find.text('Log in'));
      expect(find.byType(AdminLoginPopup), findsNothing);
      expect(find.text('Signed in as admin'), findsOneWidget);
      expect(backend.adminTokens.token, 'tok');
      expect(jsonDecode(backend.requests.last.body), {'email': 'admin@example.com', 'password': 'right'});
    });

    testWidgets('too many attempts says so', (tester) async {
      await tester.pumpWidget(home());
      await longPressTitle(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Email'), 'a@b.c');
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'x');
      await tester.pump();
      backend.failAt('POST', '/v1/admin/login', status: 429, code: 'rate_limited');
      await tapAndSettle(tester, find.text('Log in'));
      expect(find.text('Too many attempts. Try again in a minute.'), findsOneWidget);
    });

    testWidgets('the email takes no spaces', (tester) async {
      await tester.pumpWidget(home());
      await longPressTitle(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Email'), ' admin @example.com ');
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'pw');
      await tester.pump();
      backend.answerAt('POST', '/v1/admin/login', {'token': 'tok'});
      await tapAndSettle(tester, find.text('Log in'));
      expect(jsonDecode(backend.requests.last.body)['email'], 'admin@example.com');
    });

    testWidgets('log in stays off until both fields are filled', (tester) async {
      await tester.pumpWidget(home());
      await longPressTitle(tester);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(backend.requests, isEmpty);
      final button = find.ancestor(of: find.text('Log in'), matching: find.byType(RefreshButton));
      expect(tester.widget<RefreshButton>(button).onPressed, isNull);
    });

    testWidgets('signed in, a long-press offers to log out', (tester) async {
      backend.adminTokens.token = 'tok';
      await tester.pumpWidget(home());
      await longPressTitle(tester);
      expect(find.byType(AdminLoginPopup), findsNothing);
      expect(find.text('Signed in as admin'), findsOneWidget);

      await tapAndSettle(tester, find.text('Log out'));
      expect(backend.adminTokens.token, isNull);
      expect(backend.admin.isAdmin, isFalse);
    });
  });

  group('feedback detail', () {
    Future<void> open(
      WidgetTester tester, {
      Map<String, dynamic>? item,
      List<Map<String, dynamic>>? comments,
      bool admin = false,
      String? anonId = FakeAnonIdSource.createdId,
      ThemeData? theme,
    }) async {
      if (admin) backend.adminTokens.token = 'tok';
      backend.answerAt('GET', _item, item ?? feedbackJson(3, status: 'planned', commentCount: 1));
      backend.answerAt('GET', _comments, commentPageJson(comments ?? [commentJson(1, text: 'Me too')]));
      final feedback = backend.repository();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? ThemeData.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FeedbackDetailScreen(
                        number: 3,
                        createController: () => FeedbackDetailController(
                          number: 3,
                          feedback: feedback,
                          comments: backend.commentRepository(feedback),
                          admin: backend.admin,
                        ),
                        postGate: PostGate(identity: IdentityRepository(FakeAnonIdSource(id: anonId))),
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('a user sees Timeline but no ✏️, and GitHub only with a link', (tester) async {
      await open(tester);
      expect(timelineButton, findsOneWidget);
      expect(githubButton, findsNothing);
      expect(pencil, findsNothing);
      expect(find.byTooltip('Edit comment'), findsNothing);
    });

    testWidgets('the GitHub button shows when a link is set', (tester) async {
      await open(tester, item: feedbackJson(3, status: 'done', githubUrl: 'https://github.com/a/b/issues/1'));
      expect(githubButton, findsOneWidget);
    });

    testWidgets('the Timeline sheet lists the history, with a retry on failure', (tester) async {
      await open(tester);
      backend.failAt('GET', '$_item/timeline');
      await tapAndSettle(tester, timelineButton);
      expect(find.byType(TimelineSheet), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      backend.answerAt('GET', '$_item/timeline', {
        'items': [
          {'kind': 'created', 'at': '2026-10-01T10:00:00.000Z'},
          {'kind': 'edited', 'at': '2026-10-02T10:00:00.000Z'},
          {'kind': 'planned', 'at': '2026-10-03T10:00:00.000Z'},
          {'kind': 'in_progress', 'at': '2026-10-04T10:00:00.000Z'},
        ],
      });
      await tapAndSettle(tester, find.text('Try again'));
      expect(find.text('Feedback created'), findsOneWidget);
      expect(find.text('Feedback edited'), findsOneWidget);
      expect(find.descendant(of: find.byType(TimelineSheet), matching: find.text('planned')), findsOneWidget);
      expect(find.descendant(of: find.byType(TimelineSheet), matching: find.text('in progress')), findsOneWidget);
    });

    testWidgets('the admin sets status, cost and link; the header follows', (tester) async {
      await open(tester, admin: true);
      expect(pencil, findsOneWidget);

      await tapAndSettle(tester, pencil);
      expect(find.byType(AdminEditFeedbackSheet), findsOneWidget);
      // 🗑 also with a status set.
      expect(find.text('Delete'), findsOneWidget);

      await tapAndSettle(tester, find.bySemanticsLabel('Progress'));
      await tapAndSettle(tester, find.descendant(of: find.byType(Overlay), matching: find.text('done')).last);
      await tester.enterText(find.widgetWithText(TextField, 'Cost'), '49,99');
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'GitHub issue link'), 'https://github.com/a/b/issues/7');
      await tester.pump();
      backend.answerAt(
        'PATCH',
        _admin,
        feedbackJson(3, status: 'done', costCents: 4999, githubUrl: 'https://github.com/a/b/issues/7'),
      );
      await tapAndSettle(tester, find.text('Save'));

      final patch = backend.requests.lastWhere((r) => r.method == 'PATCH');
      expect(patch.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(patch.body), {
        'status': 'done',
        'costCents': 4999,
        'githubUrl': 'https://github.com/a/b/issues/7',
      });
      expect(find.byType(AdminEditFeedbackSheet), findsNothing);
      expect(find.widgetWithText(AppBar, 'done'), findsOneWidget);
      expect(githubButton, findsOneWidget);
    });

    testWidgets('Progress and Cost keep the same height, with or without a status', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      Size progress() => tester.getSize(
        find.descendant(of: find.byType(AdminEditFeedbackSheet), matching: find.byType(InputDecorator)).first,
      );
      Size cost() => tester.getSize(find.widgetWithText(TextField, 'Cost').first);
      expect(progress().height, cost().height);
      await tapAndSettle(tester, find.bySemanticsLabel('Progress'));
      await tapAndSettle(tester, find.text('no status'));
      expect(progress().height, cost().height);
    });

    // Johannes, M2 test: a status must never need a cost.
    for (final (label, json) in [('planned', 'planned'), ('in progress', 'in_progress'), ('done', 'done')]) {
      testWidgets('"$label" saves without a cost', (tester) async {
        await open(tester, admin: true, item: feedbackJson(3));
        await tapAndSettle(tester, pencil);
        await tapAndSettle(tester, find.bySemanticsLabel('Progress'));
        await tapAndSettle(tester, find.descendant(of: find.byType(Overlay), matching: find.text(label)).last);
        backend.answerAt('PATCH', _admin, feedbackJson(3, status: json));
        await tapAndSettle(tester, find.text('Save'));

        expect(find.byType(AdminEditFeedbackSheet), findsNothing);
        final patch = backend.requests.lastWhere((r) => r.method == 'PATCH');
        expect(jsonDecode(patch.body), {'status': json, 'costCents': null, 'githubUrl': null});
        expect(find.widgetWithText(AppBar, label), findsOneWidget);
      });
    }

    testWidgets('"no status" clears the status', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, find.bySemanticsLabel('Progress'));
      await tapAndSettle(tester, find.text('no status'));
      backend.answerAt('PATCH', _admin, feedbackJson(3));
      await tapAndSettle(tester, find.text('Save'));
      expect(jsonDecode(backend.requests.last.body), {'status': null, 'costCents': null, 'githubUrl': null});
    });

    testWidgets('a bad cost or link shows why and sends nothing', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tester.enterText(find.widgetWithText(TextField, 'Cost'), '1.234');
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'GitHub issue link'), 'https://gitlab.com/a');
      await tester.pump();
      await tapAndSettle(tester, find.text('Save'));
      expect(find.text('Enter an amount like 50 or 49.99.'), findsOneWidget);
      expect(find.text('Enter a link that starts with https://github.com/'), findsOneWidget);
      expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    testWidgets('saving nothing new sends nothing', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, find.text('Save'));
      expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    // Someone else's feedback asks for the rule instead (moderation_test.dart).
    testWidgets('delete on the admin\'s own feedback asks first, then deletes and leaves the screen', (tester) async {
      await open(tester, admin: true, item: feedbackJson(3, isMine: true));
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, find.text('Delete'));
      expect(find.text('Delete this feedback and all its comments?'), findsOneWidget);
      await tapAndSettle(tester, find.text('Keep'));
      expect(backend.requests.where((r) => r.method == 'DELETE'), isEmpty);

      await tapAndSettle(tester, find.text('Delete'));
      backend.answerAt('DELETE', _item, {'number': 3});
      await tapAndSettle(tester, find.text('Delete').last);

      expect(backend.requests.last.method, 'DELETE');
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text('Feedback deleted.'), findsOneWidget);
    });

    testWidgets('an expired login signs out and says so', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tester.enterText(find.widgetWithText(TextField, 'Cost'), '5');
      await tester.pump();
      backend.failAt('PATCH', _admin, status: 401, code: 'unauthorized');
      await tapAndSettle(tester, find.text('Save'));

      expect(find.text('Admin login expired. Long-press the title to sign in again.'), findsOneWidget);
      expect(backend.admin.isAdmin, isFalse);
      expect(pencil, findsNothing);
    });

    testWidgets('admin comments carry the Admin label; the admin may edit any comment', (tester) async {
      await open(
        tester,
        admin: true,
        comments: [
          commentJson(2, text: 'From the team', isAdmin: true),
          commentJson(1, text: 'Me too'),
        ],
      );
      expect(find.text('Admin'), findsOneWidget);
      expect(find.byTooltip('Edit comment'), findsNWidgets(2));
    });

    testWidgets('a user also sees the Admin label', (tester) async {
      await open(tester, comments: [commentJson(2, text: 'From the team', isAdmin: true)]);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.byTooltip('Edit comment'), findsNothing);
    });

    testWidgets('the admin comments without the privacy notice or an ID', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await open(tester, admin: true, anonId: null);
      await tapAndSettle(tester, find.byTooltip('Write a comment'));
      await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'We are on it');
      await tester.pump();
      backend.answerAt('POST', _comments, {
        'comment': commentJson(9, text: 'We are on it', isAdmin: true),
        'feedback': feedbackJson(3, status: 'planned', commentCount: 2),
      });
      await tapAndSettle(tester, find.byTooltip('Send'));

      expect(find.byType(PrivacyNoticeSheet), findsNothing);
      final post = backend.requests.lastWhere((r) => r.method == 'POST');
      expect(post.headers['Authorization'], 'Bearer tok');
      expect(post.headers.containsKey('X-Anon-Id'), isFalse);
    });

    testWidgets('a user without an ID still gets the privacy notice', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await open(tester, anonId: null);
      await tapAndSettle(tester, find.byTooltip('Write a comment'));
      await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hi');
      await tester.pump();
      await tapAndSettle(tester, find.byTooltip('Send'));
      expect(find.byType(PrivacyNoticeSheet), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('the edit sheet fits a small phone ($brightness)', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await open(
          tester,
          admin: true,
          item: feedbackJson(3, status: 'in_progress', costCents: 5000, githubUrl: 'https://github.com/a/b/issues/1'),
          theme: ThemeData(brightness: brightness),
        );
        await tapAndSettle(tester, pencil);
        expect(tester.takeException(), isNull);
        expect(find.text('in progress'), findsWidgets);
        expect(find.widgetWithText(TextField, '50'), findsOneWidget);
        await tester.enterText(find.widgetWithText(TextField, 'Cost'), '1.234');
        await tester.pump();
        await tapAndSettle(tester, find.text('Save'));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
