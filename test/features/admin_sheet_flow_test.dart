import 'dart:convert';

import 'package:community_package/src/core/navigation/community_screens.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_comment_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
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
/// Save there end on the detail, and the next sheet never slides in over
/// the one that is closing.
void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend()..adminTokens.token = 'tok';
  });

  final adminSheet = find.byType(AdminEditFeedbackSheet);
  final editSheet = find.byType(EditFeedbackSheet);
  final commentSheet = find.byType(EditCommentSheet);

  Future<void> open(WidgetTester tester, Map<String, dynamic> item) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    backend.answerAt('GET', _item, item);
    backend.answerAt('GET', _comments, commentPageJson([commentJson(7, text: 'Not for me')]));
    final feedback = backend.repository();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => CommunityScreens(screens: const [], child: child!),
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
    testWidgets('$name: Cancel in the edit sheet goes back to the detail', (tester) async {
      await open(tester, item);
      await openEditSheet(tester, cardText);
      await tapAndSettle(tester, inEdit('Cancel'));
      expect(editSheet, findsNothing);
      expect(adminSheet, findsNothing);
      expect(find.byType(FeedbackDetailScreen), findsOneWidget);
      expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    testWidgets('$name: Save in the edit sheet saves and goes back to the detail', (tester) async {
      await open(tester, item);
      await openEditSheet(tester, cardText);
      final field = find.descendant(of: editSheet, matching: find.byType(TextField)).first;
      await tester.enterText(field, 'Clearer words');
      await tester.pump();
      backend.answerAt('PATCH', _item, {...item, 'text': 'Clearer words', 'description': 'Clearer words'});
      await tapAndSettle(tester, inEdit('Save'));
      expect(backend.requests.where((r) => r.method == 'PATCH'), hasLength(1));
      expect(editSheet, findsNothing);
      expect(adminSheet, findsNothing);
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
}
