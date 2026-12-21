import 'dart:convert';

import 'package:community_package/src/config/screen_node.dart';
import 'package:community_package/src/core/navigation/community_screens.dart';
import 'package:community_package/src/core/widgets/community_menu.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/admin/presentation/moderation_dialog.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_comment_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/new_feedback/presentation/problem_fields.dart';
import 'package:community_package/src/features/new_feedback/presentation/screen_picker_sheet.dart';
import 'package:community_package/src/features/privacy/presentation/post_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';
import 'edit_feedback_test.dart' show problemJson;

const _item = '/v1/feedback/3';
const _comments = '/v1/feedback/3/comments';

/// The admin's ✏️ sheet leads to the edit sheet (tap the card); Cancel and
/// Save there bring the admin sheet back, and the next sheet never slides
/// in over the one that is closing.
void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend()..adminTokens.token = 'tok';
  });

  final adminSheet = find.byType(AdminEditFeedbackSheet);
  final editSheet = find.byType(EditFeedbackSheet);
  final commentSheet = find.byType(EditCommentSheet);

  Future<void> open(WidgetTester tester, Map<String, dynamic> item, {List<ScreenNode> screens = const []}) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    backend.answerAt('GET', _item, item);
    backend.answerAt('GET', _comments, commentPageJson([commentJson(7, text: 'Not for me')]));
    final feedback = backend.repository();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => CommunityScreens(screens: screens, child: child!),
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

  /// ✏️, then the card in the admin sheet: the edit sheet comes only once
  /// the admin sheet has slid away.
  Future<void> openEditSheet(WidgetTester tester, String cardText) async {
    await tapAndSettle(tester, find.byTooltip('Edit feedback'));
    expect(adminSheet, findsOneWidget);
    await tester.tap(find.descendant(of: adminSheet, matching: find.text(cardText)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(adminSheet, findsOneWidget, reason: 'still sliding away');
    expect(editSheet, findsNothing, reason: 'not over the closing sheet');
    await tester.pumpAndSettle();
    expect(adminSheet, findsNothing);
    expect(editSheet, findsOneWidget);
  }

  Finder inEdit(String text) => find.descendant(of: editSheet, matching: find.text(text));

  for (final (name, item, cardText) in [
    ('Improvement', feedbackJson(3, type: 'improvement'), 'Feedback 3'),
    ('Idea', feedbackJson(3), 'Feedback 3'),
    ('Problem', problemJson(isMine: false), 'It crashes'),
  ]) {
    testWidgets('$name: the edit sheet has only Cancel and Save', (tester) async {
      await open(tester, item);
      await openEditSheet(tester, cardText);
      expect(inEdit('Cancel'), findsOneWidget);
      expect(inEdit('Save'), findsOneWidget);
      expect(inEdit('Delete'), findsNothing);
    });

    testWidgets('$name: Cancel in the edit sheet goes back to the admin sheet', (tester) async {
      await open(tester, item);
      await openEditSheet(tester, cardText);
      await tester.tap(inEdit('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(adminSheet, findsNothing, reason: 'not over the closing sheet');
      await tester.pumpAndSettle();
      expect(editSheet, findsNothing);
      expect(adminSheet, findsOneWidget);
      expect(find.descendant(of: adminSheet, matching: find.text(cardText)), findsOneWidget);
      expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    testWidgets('$name: Save in the edit sheet saves and goes back to the admin sheet with the new text', (tester) async {
      await open(tester, item);
      await openEditSheet(tester, cardText);
      final field = find.descendant(of: editSheet, matching: find.byType(TextField)).first;
      await tester.enterText(field, 'Clearer words');
      await tester.pump();
      backend.answerAt('PATCH', _item, {...item, 'text': 'Clearer words', 'description': 'Clearer words'});
      await tapAndSettle(tester, inEdit('Save'));
      expect(backend.requests.where((r) => r.method == 'PATCH'), hasLength(1));
      expect(editSheet, findsNothing);
      expect(adminSheet, findsOneWidget);
      expect(find.descendant(of: adminSheet, matching: find.text('Clearer words')), findsOneWidget);
    });

    testWidgets('$name: closing the edit sheet by tapping outside goes back to the admin sheet', (tester) async {
      await open(tester, item);
      await openEditSheet(tester, cardText);
      await tester.tapAt(const Offset(195, 5));
      await tester.pumpAndSettle();
      expect(editSheet, findsNothing);
      expect(adminSheet, findsOneWidget);
    });
  }

  testWidgets('a comment: Cancel and Save in the admin\'s Edit comment sheet go back to the detail', (tester) async {
    await open(tester, feedbackJson(3));
    final pencil = find.byTooltip('Edit comment');

    await tapAndSettle(tester, pencil);
    await tapAndSettle(tester, find.descendant(of: commentSheet, matching: find.text('Cancel')));
    expect(commentSheet, findsNothing);

    await tapAndSettle(tester, pencil);
    await tester.enterText(find.descendant(of: commentSheet, matching: find.byType(TextField)), 'Kept short');
    backend.answerAt('PATCH', '/v1/comments/7', {'comment': commentJson(7, text: 'Kept short', edited: true)});
    await tapAndSettle(tester, find.descendant(of: commentSheet, matching: find.text('Save')));
    expect(jsonDecode(backend.requests.lastWhere((r) => r.method == 'PATCH').body), {'text': 'Kept short'});
    expect(commentSheet, findsNothing);
    expect(find.text('Kept short'), findsOneWidget);
  });

  // Round 4: Johannes tapped again while the admin sheet slid away. The
  // tap reached the ✏️ below, a second admin sheet opened under the edit
  // sheet, and Cancel there led back to it.
  for (final (name, item, cardText) in [
    ('Improvement', feedbackJson(3, type: 'improvement'), 'Feedback 3'),
    ('Idea', feedbackJson(3), 'Feedback 3'),
    ('Problem', problemJson(isMine: false), 'It crashes'),
  ]) {
    testWidgets('$name: a tap on ✏️ while the admin sheet slides away opens nothing more', (tester) async {
      await open(tester, item);
      await tapAndSettle(tester, find.byTooltip('Edit feedback'));
      await tester.tap(find.descendant(of: adminSheet, matching: find.text(cardText)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byTooltip('Edit feedback'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(adminSheet, findsNothing);
      expect(editSheet, findsOneWidget);

      await tapAndSettle(tester, inEdit('Cancel'));
      expect(editSheet, findsNothing);
      expect(adminSheet, findsOneWidget);
    });
  }

  testWidgets('the admin sheet: a tap on ✏️ while it slides away after Cancel opens no second one', (tester) async {
    await open(tester, feedbackJson(3));
    await tapAndSettle(tester, find.byTooltip('Edit feedback'));
    await tester.tap(find.descendant(of: adminSheet, matching: find.text('Cancel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byTooltip('Edit feedback'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(adminSheet, findsNothing);

    // Once it is gone, ✏️ opens it again.
    await tapAndSettle(tester, find.byTooltip('Edit feedback'));
    expect(adminSheet, findsOneWidget);
  });

  testWidgets('the admin sheet: the status menu returns to it; Save ends on the detail', (tester) async {
    await open(tester, feedbackJson(3));
    await tapAndSettle(tester, find.byTooltip('Edit feedback'));
    await tapAndSettle(tester, find.bySemanticsLabel('Progress'));
    await tapAndSettle(tester, find.byType(CommunityMenuRow).at(1));
    expect(find.byType(CommunityMenuFrame), findsNothing);
    expect(adminSheet, findsOneWidget);

    backend.answerAt('PATCH', '/v1/admin/feedback/3', feedbackJson(3, status: 'planned'));
    await tapAndSettle(tester, find.descendant(of: adminSheet, matching: find.text('Save')));
    expect(adminSheet, findsNothing);
    expect(editSheet, findsNothing);
    expect(find.byType(FeedbackDetailScreen), findsOneWidget);
  });

  testWidgets('the admin sheet on someone else\'s feedback: the Violation popup\'s Cancel returns to the sheet', (tester) async {
    await open(tester, feedbackJson(3));
    await tapAndSettle(tester, find.byTooltip('Edit feedback'));
    await tapAndSettle(tester, find.descendant(of: adminSheet, matching: find.text('Delete')));
    expect(find.byType(ModerationDialog), findsOneWidget);

    // Its reason menu returns to the popup.
    await tapAndSettle(tester, find.bySemanticsLabel('select Violation'));
    await tapAndSettle(tester, find.byType(CommunityMenuRow).first);
    expect(find.byType(ModerationDialog), findsOneWidget);

    await tapAndSettle(tester, find.descendant(of: find.byType(ModerationDialog), matching: find.text('Cancel')));
    expect(find.byType(ModerationDialog), findsNothing);
    expect(adminSheet, findsOneWidget);
    expect(backend.requests.where((r) => r.method != 'GET'), isEmpty);
  });

  testWidgets('the admin sheet on the admin\'s own feedback: Keep returns to the sheet', (tester) async {
    await open(tester, feedbackJson(3, isMine: true));
    await tapAndSettle(tester, find.byTooltip('Edit feedback'));
    await tapAndSettle(tester, find.descendant(of: adminSheet, matching: find.text('Delete')));
    await tapAndSettle(tester, find.text('Keep'));
    expect(find.byType(Dialog), findsNothing);
    expect(adminSheet, findsOneWidget);
  });

  testWidgets('the edit sheet: the screen picker returns to it, and opens once', (tester) async {
    await open(
      tester,
      feedbackJson(3, type: 'improvement'),
      screens: const [
        ScreenNode('Inventory', children: [ScreenNode('Sell Items'), ScreenNode('Edit Item')]),
      ],
    );
    await openEditSheet(tester, 'Feedback 3');
    final field = find.descendant(of: editSheet, matching: find.byType(ScreenPickerField));
    await tapAndSettle(tester, field);
    expect(find.byType(ScreenPickerSheet), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(ScreenPickerSheet), matching: find.text('Edit Item')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    // The picker slides away: a tap on the field opens no second one.
    await tester.tap(field, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(ScreenPickerSheet), findsNothing);
    expect(editSheet, findsOneWidget);
    expect(inEdit('Inventory → Edit Item'), findsOneWidget);

    await tapAndSettle(tester, inEdit('Cancel'));
    expect(editSheet, findsNothing);
    expect(adminSheet, findsOneWidget);
  });

  testWidgets('the edit sheet: the type menu returns to it', (tester) async {
    await open(tester, feedbackJson(3));
    await openEditSheet(tester, 'Feedback 3');
    await tapAndSettle(tester, find.bySemanticsLabel('Type'));
    await tapAndSettle(tester, find.byType(CommunityMenuRow).first);
    expect(find.byType(CommunityMenuFrame), findsNothing);
    expect(editSheet, findsOneWidget);
    expect(inEdit('edit Improvement'), findsOneWidget);
  });

  // Values typed in the admin sheet and not saved yet come back with it.
  Future<void> fillAdminSheet(WidgetTester tester) async {
    await tapAndSettle(tester, find.bySemanticsLabel('Progress'));
    await tapAndSettle(tester, find.byType(CommunityMenuRow).at(1));
    final fields = find.descendant(of: adminSheet, matching: find.byType(TextField));
    await tester.enterText(fields.at(0), '12.50');
    await tester.enterText(fields.at(1), 'https://github.com/o/r/issues/1');
    await tester.pump();
  }

  void expectAdminValues(WidgetTester tester) {
    expect(find.descendant(of: adminSheet, matching: find.text('planned')), findsOneWidget);
    final fields = find.descendant(of: adminSheet, matching: find.byType(TextField));
    expect(tester.widget<TextField>(fields.at(0)).controller!.text, '12.50');
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, 'https://github.com/o/r/issues/1');
  }

  for (final how in ['Cancel', 'Save', 'outside']) {
    testWidgets('the admin sheet keeps its unsaved values after the edit sheet ($how)', (tester) async {
      await open(tester, feedbackJson(3));
      await tapAndSettle(tester, find.byTooltip('Edit feedback'));
      await fillAdminSheet(tester);
      await tapAndSettle(tester, find.descendant(of: adminSheet, matching: find.text('Feedback 3')));
      expect(editSheet, findsOneWidget);
      switch (how) {
        case 'Cancel':
          await tapAndSettle(tester, inEdit('Cancel'));
        case 'Save':
          await tester.enterText(find.descendant(of: editSheet, matching: find.byType(TextField)).first, 'Clearer words');
          await tester.pump();
          backend.answerAt('PATCH', _item, {...feedbackJson(3), 'text': 'Clearer words'});
          await tapAndSettle(tester, inEdit('Save'));
        default:
          await tester.tapAt(const Offset(195, 5));
          await tester.pumpAndSettle();
      }
      expect(editSheet, findsNothing);
      expect(adminSheet, findsOneWidget);
      expectAdminValues(tester);
      if (how == 'Save') expect(find.descendant(of: adminSheet, matching: find.text('Clearer words')), findsOneWidget);

      // Saved only now, with the values kept.
      backend.answerAt('PATCH', '/v1/admin/feedback/3', feedbackJson(3, status: 'planned'));
      await tapAndSettle(tester, find.descendant(of: adminSheet, matching: find.text('Save')));
      expect(jsonDecode(backend.requests.lastWhere((r) => r.url.path == '/v1/admin/feedback/3').body), {
        'status': 'planned',
        'costCents': 1250,
        'githubUrl': 'https://github.com/o/r/issues/1',
      });
      expect(adminSheet, findsNothing);
    });
  }

  testWidgets('a tap on ✏️ while the edit sheet slides away opens one admin sheet only', (tester) async {
    await open(tester, feedbackJson(3));
    await openEditSheet(tester, 'Feedback 3');
    await tester.tap(inEdit('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byTooltip('Edit feedback'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(editSheet, findsNothing);
    expect(adminSheet, findsOneWidget);
  });

  testWidgets('a comment: a tap on ✏️ while its sheet slides away opens no second one; Keep returns to it', (tester) async {
    await open(tester, feedbackJson(3));
    final pencil = find.byTooltip('Edit comment');
    await tapAndSettle(tester, pencil);
    await tester.tap(find.descendant(of: commentSheet, matching: find.text('Cancel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(pencil, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(commentSheet, findsNothing);

    // The admin's Delete on someone else's comment: the Violation popup.
    await tapAndSettle(tester, pencil);
    await tapAndSettle(tester, find.descendant(of: commentSheet, matching: find.text('Delete')));
    await tapAndSettle(tester, find.descendant(of: find.byType(ModerationDialog), matching: find.text('Cancel')));
    expect(commentSheet, findsOneWidget);
    await tapAndSettle(tester, find.descendant(of: commentSheet, matching: find.text('Cancel')));
    expect(commentSheet, findsNothing);
  });
}
