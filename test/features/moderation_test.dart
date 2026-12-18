import 'dart:async';
import 'dart:convert';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/core/theme/community_theme.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/utils/formatters.dart';
import 'package:community_package/src/core/widgets/community_text_field.dart';
import 'package:community_package/src/core/widgets/notice_popup.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:community_package/src/data/models/block_info.dart';
import 'package:community_package/src/data/models/moderation_notice.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/admin/presentation/moderation_dialog.dart';
import 'package:community_package/src/features/community_home/presentation/community_home_screen.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_comment_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/privacy/presentation/post_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _item = '/v1/feedback/3';
const _comments = '/v1/feedback/3/comments';
const _removals = '/v1/admin/removals';

/// `details` of a `blocked` error, as the backend sends them.
Map<String, dynamic> blockedDetails({
  String reason = 'hate',
  String? note = 'Please stay kind.',
  String until = '2026-11-17T09:30:00.000Z',
  String targetType = 'comment',
  String targetText = 'Rude words',
  int feedbackNumber = 3,
}) => {
  'reason': reason,
  'until': until,
  'targetType': targetType,
  'targetText': targetText,
  'feedbackNumber': feedbackNumber,
  'note': note,
};

/// A notice as `GET /v1/me/notices` sends it.
Map<String, dynamic> noticeJson(
  int id, {
  String reason = 'unrelated',
  String? note,
  String? until,
  String targetType = 'feedback',
  String targetText = 'Off topic',
  int feedbackNumber = 12,
}) => {
  'id': id,
  'targetType': targetType,
  'feedbackNumber': feedbackNumber,
  'targetText': targetText,
  'reason': reason,
  'note': note,
  'until': until,
  'createdAt': '2026-11-10T09:30:00.000Z',
};

void main() {
  late FakeBackend backend;
  final l = CommunityLocalizations.forLocale(const Locale('en'));

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend();
  });

  final pencil = find.byTooltip('Edit feedback');
  final adminSheet = find.byType(AdminEditFeedbackSheet);
  final commentSheet = find.byType(EditCommentSheet);
  final dialog = find.byType(ModerationDialog);
  final popup = find.byType(NoticePopup);
  final blockButton = find.text('Block user');

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('notices', () {
    test('are read from a blocked error, without any user ID', () {
      final error = AppError(AppErrorType.blocked, code: 'blocked', details: blockedDetails(reason: 'private_info'));
      expect(
        blockedNoticeOf(error),
        ModerationNotice(
          reason: BlockReason.privateInfo,
          note: 'Please stay kind.',
          until: DateTime.utc(2026, 11, 17, 9, 30),
          targetType: BlockTarget.comment,
          targetText: 'Rude words',
          feedbackNumber: 3,
        ),
      );
    });

    test('are read from GET /me/notices, with their ID, and without a block once it ended', () {
      final notice = ModerationNotice.fromJson(noticeJson(4, note: 'Off topic here'));
      expect(notice.id, 4);
      expect(notice.reason, BlockReason.unrelated);
      expect(notice.note, 'Off topic here');
      expect(notice.until, isNull);
      expect(notice.targetType, BlockTarget.feedback);
      expect(notice.feedbackNumber, 12);
    });

    test('an unknown rule still gives the notice, without a reason', () {
      final error = AppError(AppErrorType.blocked, code: 'blocked', details: blockedDetails(reason: 'spam'));
      expect(blockedNoticeOf(error)?.reason, isNull);
    });

    test('other errors and unreadable details give null', () {
      expect(blockedNoticeOf(const AppError(AppErrorType.network)), isNull);
      expect(blockedNoticeOf(const AppError(AppErrorType.blocked, code: 'blocked')), isNull);
      expect(blockedNoticeOf(const AppError(AppErrorType.blocked, code: 'blocked', details: {'until': 5})), isNull);
    });

    test('messages: blocked, and content without an author', () {
      expect(errorMessage(l, const AppError(AppErrorType.blocked, code: 'blocked')), 'You are blocked');
      expect(
        errorMessage(l, const AppError(AppErrorType.badRequest, code: 'bad_request', details: {'field': 'author'})),
        'This content has no author who could be blocked.',
      );
    });

    test('every rule has a label', () {
      expect(BlockReason.values.map((r) => blockReasonLabel(l, r)), [
        'Private information',
        'Unrelated content',
        'Harassment or hate speech',
      ]);
      expect(BlockReason.values.map(blockReasonValue), ['private_info', 'unrelated', 'hate']);
    });

    test('the admin\'s choice leaves out an empty note and no block', () {
      expect(const ModerationChoice(reason: BlockReason.hate).toJson(), {'reason': 'hate'});
      expect(
        const ModerationChoice(reason: BlockReason.privateInfo, note: 'Hi', days: 3).toJson(),
        {'reason': 'private_info', 'note': 'Hi', 'days': 3},
      );
    });
  });

  Future<void> open(
    WidgetTester tester, {
    Map<String, dynamic>? item,
    List<Map<String, dynamic>>? comments,
    bool admin = false,
    ThemeData? theme,
    Size? size,
  }) async {
    tester.view.physicalSize = size ?? const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (admin) backend.adminTokens.token = 'tok';
    backend.answerAt('GET', _item, item ?? feedbackJson(3, commentCount: 2));
    backend.answerAt(
      'GET',
      _comments,
      commentPageJson(comments ?? [commentJson(1, text: 'Rude words'), commentJson(2, text: 'Admin note', isAdmin: true)]),
    );
    final feedback = backend.repository();
    await tester.pumpWidget(
      MaterialApp(
        // The package's line heights, as under its navigator.
        theme: communityTheme(theme ?? ThemeData.dark()),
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
                      postGate: PostGate(
                        identity: IdentityRepository(FakeAnonIdSource(id: FakeAnonIdSource.createdId)),
                      ),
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

  /// Picks [reason], and types [note] and [days], in the open Violation popup.
  Future<void> fillDialog(WidgetTester tester, {String? reason, String? note, String? days}) async {
    if (reason != null) {
      await tapAndSettle(tester, find.bySemanticsLabel('select Violation'));
      await tapAndSettle(tester, find.descendant(of: find.byType(Overlay), matching: find.text(reason)).last);
    }
    final fields = find.descendant(of: dialog, matching: find.byType(TextField));
    if (note != null) {
      await tester.enterText(fields.at(0), note);
      await tester.pump();
    }
    if (days != null) {
      await tester.enterText(fields.at(1), days);
      await tester.pump();
    }
  }

  Finder commentEdit(String text) => find.descendant(
    // The comment's own Column: its meta row and its text.
    of: find.ancestor(of: find.text(text), matching: find.byType(Column)).at(1),
    matching: find.byTooltip('Edit comment'),
  );

  Finder deleteIn(Finder parent) => find.descendant(of: parent, matching: find.text('Delete'));

  group('the admin deletes someone else\'s', () {
    testWidgets('feedback: the rule, a note and a block, and the screen closes', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      expect(find.descendant(of: adminSheet, matching: blockButton), findsNothing);

      await tapAndSettle(tester, deleteIn(adminSheet));
      expect(dialog, findsOneWidget);
      expect(adminSheet, findsOneWidget, reason: 'the popup opens over the sheet, like the plain confirm');
      expect(find.text('Violation'), findsOneWidget);

      await fillDialog(tester, reason: 'Unrelated content', note: '  Stay on topic, please.  ', days: '7');
      backend.answerAt('POST', _removals, {
        'notice': true,
        'block': {'reason': 'unrelated', 'until': '2026-11-17T09:30:00.000Z'},
        'feedback': null,
      });
      await tapAndSettle(tester, deleteIn(dialog));

      final post = backend.requests.lastWhere((r) => r.method == 'POST');
      expect(post.url.path, _removals);
      expect(post.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(post.body), {
        'feedbackNumber': 3,
        'reason': 'unrelated',
        'note': 'Stay on topic, please.',
        'days': 7,
      });
      expect(adminSheet, findsNothing);
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text('User blocked and content deleted.'), findsOneWidget);
    });

    testWidgets('feedback without a block: "Feedback deleted."', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, deleteIn(adminSheet));
      await fillDialog(tester, reason: 'Private information');
      backend.answerAt('POST', _removals, {'notice': true, 'block': null, 'feedback': null});
      await tapAndSettle(tester, deleteIn(dialog));

      expect(jsonDecode(backend.requests.last.body), {'feedbackNumber': 3, 'reason': 'private_info'});
      expect(find.text('Feedback deleted.'), findsOneWidget);
    });

    testWidgets('feedback from its edit sheet (the card in the admin sheet)', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, find.descendant(of: adminSheet, matching: find.text('Feedback 3')));
      final editSheet = find.byType(EditFeedbackSheet);
      expect(editSheet, findsOneWidget);

      await tapAndSettle(tester, deleteIn(editSheet));
      expect(dialog, findsOneWidget);
      await fillDialog(tester, reason: 'Harassment or hate speech', days: '2');
      backend.answerAt('POST', _removals, {
        'notice': true,
        'block': {'reason': 'hate', 'until': '2026-11-17T09:30:00.000Z'},
        'feedback': null,
      });
      await tapAndSettle(tester, deleteIn(dialog));

      expect(jsonDecode(backend.requests.last.body), {'feedbackNumber': 3, 'reason': 'hate', 'days': 2});
      expect(editSheet, findsNothing);
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text('User blocked and content deleted.'), findsOneWidget);
    });

    testWidgets('comment: it goes, the count follows, and only a block gets a message', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      expect(find.descendant(of: commentSheet, matching: blockButton), findsNothing);

      await tapAndSettle(tester, deleteIn(commentSheet));
      expect(commentSheet, findsOneWidget);
      await fillDialog(tester, reason: 'Harassment or hate speech');
      backend.answerAt('POST', _removals, {'notice': true, 'block': null, 'feedback': feedbackJson(3, commentCount: 1)});
      await tapAndSettle(tester, deleteIn(dialog));

      expect(jsonDecode(backend.requests.last.body), {'commentId': 1, 'reason': 'hate'});
      expect(find.text('Rude words'), findsNothing);
      expect(find.text('Admin note'), findsOneWidget);
      expect(commentSheet, findsNothing);
      expect(find.byType(FeedbackDetailScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('comment with a block says so', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      await tapAndSettle(tester, deleteIn(commentSheet));
      await fillDialog(tester, reason: 'Unrelated content', days: '30');
      backend.answerAt('POST', _removals, {
        'notice': true,
        'block': {'reason': 'unrelated', 'until': '2026-12-10T09:30:00.000Z'},
        'feedback': feedbackJson(3, commentCount: 1),
      });
      await tapAndSettle(tester, deleteIn(dialog));

      expect(jsonDecode(backend.requests.last.body), {'commentId': 1, 'reason': 'unrelated', 'days': 30});
      expect(find.text('User blocked and content deleted.'), findsOneWidget);
    });

    testWidgets('content without an author is deleted, and the admin is told no one was told', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      await tapAndSettle(tester, deleteIn(commentSheet));
      await fillDialog(tester, reason: 'Unrelated content', days: '1');
      backend.answerAt('POST', _removals, {'notice': false, 'block': null, 'feedback': feedbackJson(3, commentCount: 1)});
      await tapAndSettle(tester, deleteIn(dialog));

      expect(find.text('Rude words'), findsNothing);
      expect(find.text('Deleted. It had no author to notify or block.'), findsOneWidget);
    });

    testWidgets('Cancel goes back to the sheet and sends nothing', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      await tapAndSettle(tester, deleteIn(commentSheet));
      await fillDialog(tester, reason: 'Unrelated content');
      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Cancel')));

      expect(dialog, findsNothing);
      expect(commentSheet, findsOneWidget);
      expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
    });

    testWidgets('the popup needs a rule; the note and the block are optional', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, deleteIn(adminSheet));

      await tapAndSettle(tester, deleteIn(dialog));
      expect(find.text('Pick a violation.'), findsOneWidget);
      expect(find.text('Enter 0 to 365 days.'), findsNothing);

      await fillDialog(tester, reason: 'Private information', days: '366');
      await tapAndSettle(tester, deleteIn(dialog));
      expect(find.text('Pick a violation.'), findsNothing);
      expect(find.text('Enter 0 to 365 days.'), findsOneWidget);
      expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);

      // Only digits, at most 3.
      await fillDialog(tester, days: '');
      await fillDialog(tester, days: '1a2345');
      expect(find.descendant(of: dialog, matching: find.text('123')), findsOneWidget);

      // The note stops at 200 characters.
      await fillDialog(tester, note: 'x' * 250);
      final note = find.descendant(of: dialog, matching: find.byType(TextField)).first;
      expect(tester.widget<TextField>(note).controller!.text, hasLength(200));

      // 0 days is no block.
      await fillDialog(tester, note: '', days: '0');
      backend.answerAt('POST', _removals, {'notice': true, 'block': null, 'feedback': null});
      await tapAndSettle(tester, deleteIn(dialog));
      expect(jsonDecode(backend.requests.last.body), {'feedbackNumber': 3, 'reason': 'private_info'});
    });

    testWidgets('an error keeps the content and says why', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      await tapAndSettle(tester, deleteIn(commentSheet));
      await fillDialog(tester, reason: 'Unrelated content');
      backend.failAt('POST', _removals, status: 400, code: 'bad_request', details: {'field': 'note', 'maxLength': 200});
      await tapAndSettle(tester, deleteIn(dialog));

      expect(find.text('Rude words'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('the admin\'s own content keeps the plain confirm', () {
    for (final (name, item) in [
      ('posted from this phone', feedbackJson(3, isMine: true)),
      ('posted as admin', feedbackJson(3, isAdmin: true)),
    ]) {
      testWidgets('feedback $name', (tester) async {
        await open(tester, admin: true, item: item);
        await tapAndSettle(tester, pencil);
        expect(blockButton, findsNothing);
        await tapAndSettle(tester, deleteIn(adminSheet));

        expect(dialog, findsNothing);
        expect(find.text('Delete this feedback and all its comments?'), findsOneWidget);
        backend.answerAt('DELETE', _item, {'number': 3});
        await tapAndSettle(tester, deleteIn(find.byType(Dialog)));
        expect(backend.requests.last.method, 'DELETE');
        expect(backend.requests.last.url.path, _item);
        expect(find.text('Feedback deleted.'), findsOneWidget);
      });
    }

    for (final (name, comment) in [
      ('an admin comment', commentJson(1, text: 'Rude words', isAdmin: true)),
      ('a comment from this phone', commentJson(1, text: 'Rude words', isMine: true)),
    ]) {
      testWidgets(name, (tester) async {
        await open(tester, admin: true, comments: [comment]);
        await tapAndSettle(tester, commentEdit('Rude words'));
        await tapAndSettle(tester, deleteIn(commentSheet));
        expect(dialog, findsNothing);
        expect(find.text('Delete this comment?'), findsOneWidget);
      });
    }

    testWidgets('a user deleting their own comment sees the plain confirm too', (tester) async {
      await open(tester, comments: [commentJson(1, text: 'Mine', isMine: true)]);
      await tapAndSettle(tester, commentEdit('Mine'));
      expect(blockButton, findsNothing);
      await tapAndSettle(tester, deleteIn(commentSheet));
      expect(dialog, findsNothing);
      expect(find.text('Delete this comment?'), findsOneWidget);
    });
  });

  group('the Violation popup', () {
    testWidgets('Settings-10\'s layout in the refreshed look, with the note between the rule and the days', (tester) async {
      await open(tester, admin: true, size: const Size(430, 932));
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, deleteIn(adminSheet));

      final popupMaterial = find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first;
      final popupRect = tester.getRect(popupMaterial);
      // 16 from the screen's sides, the sheet colour, radius 24.
      expect(popupRect.left, 16);
      expect(popupRect.right, 430 - 16);
      expect(tester.widget<Material>(popupMaterial).color, RefreshColors.sheet(tester.element(dialog)));

      // The title at 17 with the octagon; the field octagon; the person a line icon.
      expect(tester.widget<Text>(find.text('Violation')).style?.fontSize, RefreshTokens.titleSize);
      expect(find.descendant(of: dialog, matching: find.byType(SvgPicture)), findsNWidgets(2));
      expect(find.descendant(of: dialog, matching: find.byIcon(Icons.person_outline_rounded)), findsOneWidget);

      // Filled fields at least 48 high, 12 apart, 24 in from the popup.
      final fields = find.descendant(of: dialog, matching: find.byType(InputDecorator));
      expect(fields, findsNWidgets(3));
      final reason = tester.getRect(fields.at(0));
      final note = tester.getRect(fields.at(1));
      final days = tester.getRect(fields.at(2));
      for (final field in [reason, note, days]) {
        expect(field.height, greaterThanOrEqualTo(48));
        expect(field.left - popupRect.left, 24);
      }
      expect(note.top - reason.bottom, 12);
      expect(days.top - note.bottom, 12);
      for (var i = 0; i < 3; i++) {
        expect(tester.widget<InputDecorator>(fields.at(i)).decoration.filled, isTrue);
      }
      expect(find.descendant(of: dialog, matching: find.byType(CommunityTextField)), findsOneWidget);
      expect(find.text('Select Violation'), findsOneWidget);
      expect(find.text('Note to the author (optional)'), findsOneWidget);
      // The words, the number and the unit sit on one line.
      expect(tester.getCenter(find.text('Block User for')).dy, closeTo(days.center.dy, 1));
      expect(tester.getCenter(find.text('d')).dy, closeTo(days.center.dy, 1));

      // Cancel (outlined) left, the red Delete right, 48 high, 24 under the fields.
      final cancel = find.ancestor(of: find.descendant(of: dialog, matching: find.text('Cancel')), matching: find.byType(RefreshButton));
      final delete = find.ancestor(of: deleteIn(dialog), matching: find.byType(RefreshButton));
      expect(tester.widget<RefreshButton>(cancel).kind, RefreshButtonKind.secondary);
      expect(tester.widget<RefreshButton>(delete).kind, RefreshButtonKind.destructive);
      final cancelRect = tester.getRect(cancel);
      final deleteRect = tester.getRect(delete);
      expect(cancelRect.right, lessThan(deleteRect.left));
      expect(deleteRect.height, 48);
      expect(cancelRect.top - days.bottom, 24);
      expect(popupRect.bottom - deleteRect.bottom, 24);
    });

    for (final (name, theme) in [('dark', ThemeData.dark()), ('light', ThemeData.light())]) {
      testWidgets('fits a small phone in $name mode, with its errors', (tester) async {
        await open(tester, admin: true, theme: theme, size: const Size(320, 568));
        await tapAndSettle(tester, pencil);
        await tapAndSettle(tester, deleteIn(adminSheet));
        await fillDialog(tester, note: 'Long words ' * 30, days: '999');
        await tapAndSettle(tester, deleteIn(dialog));
        expect(find.text('Pick a violation.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('a blocked user', () {
    testWidgets('posting a comment sees the notice: rule, note, until when and the comment; the text stays', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byTooltip('Write a comment'));
      await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hello again');
      await tester.pump();
      backend.failAt('POST', _comments, status: 403, code: 'blocked', details: blockedDetails());
      await tapAndSettle(tester, find.byTooltip('Send'));

      expect(popup, findsOneWidget);
      expect(find.text('Deleted by the admin'), findsOneWidget);
      expect(find.text('Broken rule'), findsOneWidget);
      expect(find.text('Harassment or hate speech'), findsOneWidget);
      expect(find.text('Note from the admin'), findsOneWidget);
      expect(find.text('Please stay kind.'), findsOneWidget);
      expect(find.textContaining('Blocked for '), findsOneWidget);
      final local = DateTime.utc(2026, 11, 17, 9, 30).toLocal();
      expect(find.textContaining('November ${local.day}, 2026'), findsOneWidget);
      expect(find.text('Your comment on #3'), findsOneWidget);
      expect(find.descendant(of: popup, matching: find.text('Rude words')), findsOneWidget);
      // OK is the popup's one button, filled.
      final ok = find.ancestor(of: find.text('OK'), matching: find.byType(RefreshButton));
      expect(tester.widget<RefreshButton>(ok).kind, RefreshButtonKind.primary);

      await tapAndSettle(tester, find.text('OK'));
      expect(popup, findsNothing);
      expect(find.widgetWithText(TextField, 'Hello again'), findsOneWidget);
      // The server counts the notice as seen when it refuses; the app sends nothing.
      expect(backend.requests.where((r) => r.url.path.contains('/notices')), isEmpty);
    });

    testWidgets('a deleted feedback shows as "Your feedback #n", with no rule or note row when there is none', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byTooltip('Write a comment'));
      await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hi');
      await tester.pump();
      backend.failAt(
        'POST',
        _comments,
        status: 403,
        code: 'blocked',
        details: blockedDetails(reason: 'spam', note: null, targetType: 'feedback', targetText: 'Old post', feedbackNumber: 12),
      );
      await tapAndSettle(tester, find.byTooltip('Send'));
      expect(find.text('Your feedback #12'), findsOneWidget);
      expect(find.text('Old post'), findsOneWidget);
      expect(find.text('Broken rule'), findsNothing);
      expect(find.text('Note from the admin'), findsNothing);
      expect(find.textContaining('Blocked for '), findsOneWidget);
    });

    testWidgets('editing a comment shows the notice too', (tester) async {
      await open(tester, comments: [commentJson(1, text: 'Mine', isMine: true)]);
      await tapAndSettle(tester, commentEdit('Mine'));
      await tester.enterText(find.descendant(of: commentSheet, matching: find.byType(TextField)), 'Mine!');
      await tester.pump();
      backend.failAt('PATCH', '/v1/comments/1', status: 403, code: 'blocked', details: blockedDetails());
      await tapAndSettle(tester, find.text('Save'));
      expect(popup, findsOneWidget);
    });

    testWidgets('a heart shows the notice instead of a message, and the heart goes back', (tester) async {
      await open(tester);
      backend.failAt('PUT', '/v1/feedback/3/reaction', status: 403, code: 'blocked', details: blockedDetails());
      await tapAndSettle(tester, find.text('❤️ 0'));
      expect(backend.requests.last.method, 'PUT');
      expect(popup, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tapAndSettle(tester, find.text('OK'));
      expect(find.text('❤️ 0'), findsOneWidget);
    });

    for (final (name, theme) in [('dark', ThemeData.dark()), ('light', ThemeData.light())]) {
      testWidgets('the notice fits a small phone with a long text and note in $name mode', (tester) async {
        await open(tester, theme: theme, size: const Size(320, 568));
        await tapAndSettle(tester, find.byTooltip('Write a comment'));
        await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hi');
        await tester.pump();
        backend.failAt(
          'POST',
          _comments,
          status: 403,
          code: 'blocked',
          details: blockedDetails(targetText: 'Long words ' * 180, note: 'A long note ' * 16),
        );
        await tapAndSettle(tester, find.byTooltip('Send'));
        expect(popup, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('when the community screens open', () {
    const config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory');
    late BuildContext context;

    tearDown(CommunityPackage.reset);

    Future<void> openCommunity(WidgetTester tester, {String? anonId = FakeAnonIdSource.createdId}) async {
      await CommunityPackage.init(config);
      CommunityDependencies.register(
        config,
        adminTokenStore: MemoryAdminTokenStore(),
        httpClient: backend.client,
        anonIdSource: FakeAnonIdSource(id: anonId),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(CommunityPackage.openCommunity(context));
      await tester.pumpAndSettle();
    }

    Iterable<String> seenPaths() =>
        backend.requests.where((r) => r.method == 'POST' && r.url.path.endsWith('/seen')).map((r) => r.url.path);

    testWidgets('unseen notices show one after another over the first screen; OK marks each seen', (tester) async {
      backend.notices.addAll([
        noticeJson(4, note: 'Keep it about the app.'),
        noticeJson(5, reason: 'hate', targetType: 'comment', targetText: 'Rude', until: '2027-01-05T08:00:00.000Z'),
      ]);
      await openCommunity(tester);

      expect(find.byType(CommunityHomeScreen), findsOneWidget);
      expect(popup, findsOneWidget);
      expect(find.text('Your feedback #12'), findsOneWidget);
      expect(find.text('Keep it about the app.'), findsOneWidget);
      expect(find.textContaining('Blocked for '), findsNothing);

      await tapAndSettle(tester, find.text('OK'));
      expect(seenPaths(), ['/v1/me/notices/4/seen']);
      expect(popup, findsOneWidget);
      expect(find.text('Your comment on #12'), findsOneWidget);
      expect(find.textContaining('Blocked for '), findsOneWidget);

      await tapAndSettle(tester, find.text('OK'));
      expect(seenPaths(), ['/v1/me/notices/4/seen', '/v1/me/notices/5/seen']);
      expect(popup, findsNothing);
      expect(backend.notices, isEmpty);
    });

    testWidgets('a seen notice does not show again on the next opening', (tester) async {
      backend.notices.add(noticeJson(4));
      await openCommunity(tester);
      await tapAndSettle(tester, find.text('OK'));
      Navigator.of(context).pop();
      await tester.pumpAndSettle();

      unawaited(CommunityPackage.openNewFeedback(context));
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(backend.requests.where((r) => r.url.path == '/v1/me/notices'), hasLength(2));
    });

    testWidgets('Give feedback shows them too', (tester) async {
      backend.notices.add(noticeJson(4));
      await CommunityPackage.init(config);
      CommunityDependencies.register(
        config,
        adminTokenStore: MemoryAdminTokenStore(),
        httpClient: backend.client,
        anonIdSource: FakeAnonIdSource(id: FakeAnonIdSource.createdId),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(CommunityPackage.openNewFeedback(context));
      await tester.pumpAndSettle();
      expect(popup, findsOneWidget);
    });

    testWidgets('without an ID nothing is asked', (tester) async {
      await openCommunity(tester, anonId: null);
      expect(popup, findsNothing);
      expect(backend.requests, isEmpty);
    });

    testWidgets('a failed request shows nothing and keeps the screen', (tester) async {
      backend.failAt('GET', '/v1/me/notices');
      await openCommunity(tester);
      expect(popup, findsNothing);
      expect(find.byType(CommunityHomeScreen), findsOneWidget);
    });
  });
}
