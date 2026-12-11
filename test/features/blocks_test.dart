import 'dart:convert';

import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/theme/community_theme.dart';
import 'package:community_package/src/core/utils/formatters.dart';
import 'package:community_package/src/core/widgets/blocked_popup.dart';
import 'package:community_package/src/data/models/block_info.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/admin/presentation/block_user_dialog.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_comment_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/privacy/presentation/post_gate.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _item = '/v1/feedback/3';
const _comments = '/v1/feedback/3/comments';
const _blocks = '/v1/admin/blocks';

/// `details` of a `blocked` error, as the backend sends them.
Map<String, dynamic> blockedDetails({
  String reason = 'hate',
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
};

void main() {
  late FakeBackend backend;
  final l = CommunityLocalizations.forLocale(const Locale('en'));

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend();
  });

  final pencil = find.byTooltip('Edit feedback');
  // The admin sheet's 🚫 has a tooltip; the refreshed Edit Comment sheet
  // shows a "Block User" button.
  final blockButton = find.byWidgetPredicate(
    (w) => (w is Tooltip && w.message == 'block user') || (w is Text && w.data == 'Block user'),
  );
  final dialog = find.byType(BlockUserDialog);
  final popup = find.byType(BlockedPopup);

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('block details', () {
    test('are read from a blocked error, without any user ID', () {
      final error = AppError(AppErrorType.blocked, code: 'blocked', details: blockedDetails(reason: 'private_info'));
      expect(
        blockInfoOf(error),
        BlockInfo(
          reason: BlockReason.privateInfo,
          until: DateTime.utc(2026, 11, 17, 9, 30),
          targetType: BlockTarget.comment,
          targetText: 'Rude words',
          feedbackNumber: 3,
        ),
      );
    });

    test('an unknown rule still gives the block, without a reason', () {
      final error = AppError(AppErrorType.blocked, details: blockedDetails(reason: 'spam'));
      expect(blockInfoOf(error)!.reason, isNull);
    });

    test('other errors and unreadable details give null', () {
      expect(blockInfoOf(AppError(AppErrorType.badRequest, details: blockedDetails())), isNull);
      expect(blockInfoOf(const AppError(AppErrorType.blocked)), isNull);
      expect(blockInfoOf(const AppError(AppErrorType.blocked, details: {'until': 'soon'})), isNull);
    });

    test('messages: blocked, and content without an author', () {
      expect(errorMessage(l, const AppError(AppErrorType.blocked)), 'You are blocked');
      expect(
        errorMessage(l, const AppError(AppErrorType.badRequest, details: {'field': 'author'})),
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
  });

  Future<void> open(
    WidgetTester tester, {
    Map<String, dynamic>? item,
    List<Map<String, dynamic>>? comments,
    bool admin = false,
    ThemeData? theme,
    Size? size,
  }) async {
    if (size != null) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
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

  /// Picks [reason] and types [days] in the open Violation popup.
  Future<void> fillDialog(WidgetTester tester, {String? reason, String? days}) async {
    if (reason != null) {
      await tapAndSettle(tester, find.bySemanticsLabel('select Violation'));
      await tapAndSettle(tester, find.descendant(of: find.byType(Overlay), matching: find.text(reason)).last);
    }
    if (days != null) {
      await tester.enterText(find.descendant(of: dialog, matching: find.byType(TextField)), days);
      await tester.pump();
    }
  }

  Finder commentEdit(String text) => find.descendant(
    // The comment's own Column: its meta row and its text.
    of: find.ancestor(of: find.text(text), matching: find.byType(Column)).at(1),
    matching: find.byTooltip('Edit comment'),
  );

  group('the admin blocks', () {
    testWidgets('the author of the feedback: the feedback goes, and the screen closes', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      expect(find.descendant(of: find.byType(AdminEditFeedbackSheet), matching: blockButton), findsOneWidget);

      await tapAndSettle(tester, blockButton);
      expect(find.byType(AdminEditFeedbackSheet), findsNothing);
      expect(dialog, findsOneWidget);
      expect(find.text('Violation'), findsOneWidget);

      await fillDialog(tester, reason: 'Unrelated content', days: '7');
      backend.answerAt('POST', _blocks, {
        'block': {'reason': 'unrelated', 'until': '2026-11-17T09:30:00.000Z'},
        'feedback': null,
      }, status: 201);
      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));

      final post = backend.requests.lastWhere((r) => r.method == 'POST');
      expect(post.url.path, _blocks);
      expect(post.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(post.body), {'feedbackNumber': 3, 'reason': 'unrelated', 'days': 7});
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text('User blocked and content deleted.'), findsOneWidget);
    });

    testWidgets('the author of a comment: the comment goes and the count follows', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      expect(find.descendant(of: find.byType(EditCommentSheet), matching: blockButton), findsOneWidget);

      await tapAndSettle(tester, blockButton);
      await fillDialog(tester, reason: 'Harassment or hate speech', days: '30');
      backend.answerAt('POST', _blocks, {
        'block': {'reason': 'hate', 'until': '2026-12-10T09:30:00.000Z'},
        'feedback': feedbackJson(3, commentCount: 1),
      }, status: 201);
      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));

      expect(jsonDecode(backend.requests.last.body), {'commentId': 1, 'reason': 'hate', 'days': 30});
      expect(find.text('Rude words'), findsNothing);
      expect(find.text('Admin note'), findsOneWidget);
      expect(find.byType(FeedbackDetailScreen), findsOneWidget);
      expect(find.text('User blocked and content deleted.'), findsOneWidget);
    });

    for (final (name, item) in [
      ('posted from this phone', feedbackJson(3, isMine: true)),
      ('posted as admin', feedbackJson(3, isAdmin: true)),
    ]) {
      testWidgets('no 🚫 on the admin\'s own feedback ($name)', (tester) async {
        await open(tester, admin: true, item: item);
        await tapAndSettle(tester, pencil);
        expect(find.byType(AdminEditFeedbackSheet), findsOneWidget);
        expect(blockButton, findsNothing);
        expect(find.text('Delete'), findsOneWidget);
      });
    }

    testWidgets('the Violation popup: Settings-10\'s layout in the refreshed look', (tester) async {
      await open(tester, admin: true, size: const Size(430, 932));
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, blockButton);

      final popupMaterial = find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first;
      final popup = tester.getRect(popupMaterial);
      // 16 from the screen's sides, the sheet colour, radius 24.
      expect(popup.left, 16);
      expect(popup.right, 430 - 16);
      expect(tester.widget<Material>(popupMaterial).color, RefreshColors.sheet(tester.element(dialog)));

      // The title at 17 with the octagon; the field octagon; the person a line icon.
      expect(tester.widget<Text>(find.text('Violation')).style?.fontSize, RefreshTokens.titleSize);
      expect(find.descendant(of: dialog, matching: find.byType(SvgPicture)), findsNWidgets(2));
      expect(find.descendant(of: dialog, matching: find.byIcon(Icons.person_outline_rounded)), findsOneWidget);

      // Filled fields at least 48 high, 12 apart, 24 in from the popup.
      final fields = find.descendant(of: dialog, matching: find.byType(InputDecorator));
      final reason = tester.getRect(fields.at(0));
      final days = tester.getRect(fields.at(1));
      expect(reason.height, greaterThanOrEqualTo(48));
      expect(days.height, greaterThanOrEqualTo(48));
      expect(reason.left - popup.left, 24);
      expect(days.top - reason.bottom, 12);
      expect(tester.widget<InputDecorator>(fields.at(0)).decoration.filled, isTrue);
      expect(find.text('Select Violation'), findsOneWidget);
      // The words, the number and the unit sit on one line.
      expect(tester.getCenter(find.text('Block User for')).dy, closeTo(days.center.dy, 1));
      expect(tester.getCenter(find.text('d')).dy, closeTo(days.center.dy, 1));

      // Cancel (outlined) left, the red Block user right, 48 high, 24 under the fields.
      final cancel = find.ancestor(of: find.descendant(of: dialog, matching: find.text('Cancel')), matching: find.byType(RefreshButton));
      final delete = find.ancestor(of: find.descendant(of: dialog, matching: find.text('Block user')), matching: find.byType(RefreshButton));
      expect(tester.widget<RefreshButton>(cancel).kind, RefreshButtonKind.secondary);
      expect(tester.widget<RefreshButton>(delete).kind, RefreshButtonKind.destructive);
      // Side by side, or stacked with Cancel first when the label is long
      // for the test font.
      final cancelRect = tester.getRect(cancel);
      final blockRect = tester.getRect(delete);
      expect(cancelRect.right < blockRect.left || cancelRect.bottom < blockRect.top, isTrue);
      expect(tester.getSize(delete).height, 48);
      expect(cancelRect.top - days.bottom, 24);
      expect(popup.bottom - blockRect.bottom, 24);
    });

    testWidgets('no 🚫 on admin comments, nor for users', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Admin note'));
      expect(find.byType(EditCommentSheet), findsOneWidget);
      expect(blockButton, findsNothing);
    });

    testWidgets('a user editing their own comment sees no 🚫', (tester) async {
      await open(tester, comments: [commentJson(1, text: 'Mine', isMine: true)]);
      await tapAndSettle(tester, commentEdit('Mine'));
      expect(find.byType(EditCommentSheet), findsOneWidget);
      expect(blockButton, findsNothing);
    });

    testWidgets('the popup needs a rule and 1 to 365 days, and cancel sends nothing', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, blockButton);

      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));
      expect(find.text('Pick a violation.'), findsOneWidget);
      expect(find.text('Enter 1 to 365 days.'), findsOneWidget);

      await fillDialog(tester, reason: 'Private information', days: '0');
      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));
      expect(find.text('Pick a violation.'), findsNothing);
      expect(find.text('Enter 1 to 365 days.'), findsOneWidget);

      await fillDialog(tester, days: '366');
      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));
      expect(find.text('Enter 1 to 365 days.'), findsOneWidget);

      // Only digits, at most 3.
      await fillDialog(tester, days: '');
      await fillDialog(tester, days: '1a2345');
      expect(find.descendant(of: dialog, matching: find.text('123')), findsOneWidget);

      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Cancel')));
      expect(dialog, findsNothing);
      expect(backend.requests.where((r) => r.method == 'POST'), isEmpty);
      expect(find.byType(FeedbackDetailScreen), findsOneWidget);
    });

    testWidgets('content without an author says so and stays', (tester) async {
      await open(tester, admin: true);
      await tapAndSettle(tester, commentEdit('Rude words'));
      await tapAndSettle(tester, blockButton);
      await fillDialog(tester, reason: 'Unrelated content', days: '1');
      backend.failAt('POST', _blocks, status: 400, code: 'bad_request', details: {'field': 'author'});
      await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));

      expect(find.text('This content has no author who could be blocked.'), findsOneWidget);
      expect(find.text('Rude words'), findsOneWidget);
    });

    for (final (name, theme) in [('dark', ThemeData.dark()), ('light', ThemeData.light())]) {
      testWidgets('the Violation popup and the four buttons fit a small phone in $name mode', (tester) async {
        await open(tester, admin: true, theme: theme, size: const Size(320, 640));
        await tapAndSettle(tester, pencil);
        expect(tester.takeException(), isNull);
        await tapAndSettle(tester, blockButton);
        await tapAndSettle(tester, find.descendant(of: dialog, matching: find.text('Block user')));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('a blocked user', () {
    testWidgets('posting a comment sees the rule, until when and the blocked comment; the text stays', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byTooltip('Write a comment'));
      await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hello again');
      await tester.pump();
      backend.failAt('POST', _comments, status: 403, code: 'blocked', details: blockedDetails());
      await tapAndSettle(tester, find.byTooltip('Send'));

      expect(popup, findsOneWidget);
      expect(find.text('You are blocked'), findsOneWidget);
      expect(find.text('Broken rule'), findsOneWidget);
      expect(find.text('Harassment or hate speech'), findsOneWidget);
      expect(find.text('Blocked until'), findsOneWidget);
      final local = DateTime.utc(2026, 11, 17, 9, 30).toLocal();
      expect(find.textContaining('November ${local.day}, 2026'), findsOneWidget);
      expect(find.text('Your comment on #3'), findsOneWidget);
      expect(find.descendant(of: popup, matching: find.text('Rude words')), findsOneWidget);

      await tapAndSettle(tester, find.text('Close'));
      expect(popup, findsNothing);
      expect(find.widgetWithText(TextField, 'Hello again'), findsOneWidget);
    });

    testWidgets('a blocked feedback shows as "Your feedback #n", with no rule row for an unknown rule', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.byTooltip('Write a comment'));
      await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hi');
      await tester.pump();
      backend.failAt(
        'POST',
        _comments,
        status: 403,
        code: 'blocked',
        details: blockedDetails(reason: 'spam', targetType: 'feedback', targetText: 'Old post', feedbackNumber: 12),
      );
      await tapAndSettle(tester, find.byTooltip('Send'));
      expect(find.text('Your feedback #12'), findsOneWidget);
      expect(find.text('Old post'), findsOneWidget);
      expect(find.text('Broken rule'), findsNothing);
    });

    testWidgets('editing a comment shows the popup too', (tester) async {
      await open(tester, comments: [commentJson(1, text: 'Mine', isMine: true)]);
      await tapAndSettle(tester, commentEdit('Mine'));
      await tester.enterText(find.descendant(of: find.byType(EditCommentSheet), matching: find.byType(TextField)), 'Mine!');
      await tester.pump();
      backend.failAt('PATCH', '/v1/comments/1', status: 403, code: 'blocked', details: blockedDetails());
      await tapAndSettle(tester, find.text('Save'));
      expect(popup, findsOneWidget);
    });

    for (final (name, theme) in [('dark', ThemeData.dark()), ('light', ThemeData.light())]) {
      testWidgets('the popup fits a small phone with a long text in $name mode', (tester) async {
        await open(tester, theme: theme, size: const Size(320, 568));
        await tapAndSettle(tester, find.byTooltip('Write a comment'));
        await tester.enterText(find.widgetWithText(TextField, 'New comment…'), 'Hi');
        await tester.pump();
        backend.failAt(
          'POST',
          _comments,
          status: 403,
          code: 'blocked',
          details: blockedDetails(targetText: 'Long words ' * 180),
        );
        await tapAndSettle(tester, find.byTooltip('Send'));
        expect(popup, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
