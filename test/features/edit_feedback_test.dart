import 'dart:convert';

import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/utils/formatters.dart';
import 'package:community_package/src/core/widgets/blocked_popup.dart';
import 'package:community_package/src/core/widgets/feedback_card.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/data/repositories/identity_repository.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_controller.dart';
import 'package:community_package/src/features/feedback_detail/presentation/feedback_detail_screen.dart';
import 'package:community_package/src/features/privacy/presentation/post_gate.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';
import 'blocks_test.dart' show blockedDetails;

const _item = '/v1/feedback/3';
const _comments = '/v1/feedback/3/comments';

/// A Problem posted with the Problem form, with steps and a description.
Map<String, dynamic> problemJson({String? description = 'It crashes', bool isMine = true}) => {
  ...feedbackJson(3, type: 'problem', isMine: isMine),
  'steps': ['Tap plus', 'Save'],
  'description': description,
  'text': '${description == null ? '' : '$description\n\n'}1. Tap plus\n2. Save',
};

void main() {
  late FakeBackend backend;
  final l = CommunityLocalizations.forLocale(const Locale('en'));

  setUp(() {
    SharedPreferences.setMockInitialValues({IdentityRepository.rulesAgreedKey: true});
    backend = FakeBackend();
  });

  final pencil = find.byTooltip('Edit feedback');
  final sheet = find.byType(EditFeedbackSheet);
  final deleteButton = find.descendant(of: sheet, matching: find.text('Delete'));
  final saveButton = find.descendant(of: sheet, matching: find.text('Save'));
  final sheetField = find.descendant(of: sheet, matching: find.byType(TextField));

  bool saveEnabled(WidgetTester tester) =>
      tester.widget<RefreshButton>(find.ancestor(of: saveButton, matching: find.byType(RefreshButton))).onPressed !=
      null;

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {Map<String, dynamic>? item, bool admin = false, Size? size}) async {
    if (size != null) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    if (admin) backend.adminTokens.token = 'tok';
    backend.answerAt('GET', _item, item ?? feedbackJson(3, isMine: true));
    backend.answerAt('GET', _comments, commentPageJson([]));
    final feedback = backend.repository();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder:
              (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed:
                        () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder:
                                (_) => FeedbackDetailScreen(
                                  number: 3,
                                  createController:
                                      () => FeedbackDetailController(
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

  group('the author', () {
    testWidgets('sees ✏️ only on their own feedback', (tester) async {
      await open(tester, item: feedbackJson(3));
      expect(pencil, findsNothing);
    });

    testWidgets('changes an Idea into an Improvement with new text', (tester) async {
      await open(tester);
      await tapAndSettle(tester, pencil);
      expect(sheet, findsOneWidget);
      // The title follows the type.
      expect(find.descendant(of: sheet, matching: find.text('Edit Idea')), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text('#3')), findsOneWidget);
      expect(tester.widget<TextField>(sheetField).controller!.text, 'Feedback 3');

      // Only Improvement and Idea are offered.
      await tapAndSettle(tester, find.bySemanticsLabel('Type'));
      final menu = find.byType(Overlay);
      expect(find.descendant(of: menu, matching: find.text(feedbackTypeLabel(l, FeedbackType.problem))), findsNothing);
      await tapAndSettle(
        tester,
        find.descendant(of: menu, matching: find.text(feedbackTypeLabel(l, FeedbackType.improvement))).last,
      );
      expect(find.descendant(of: sheet, matching: find.text('Edit Improvement')), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text('Edit Idea')), findsNothing);
      await tester.enterText(sheetField, '  Scan QR codes too ');
      backend.answerAt('PATCH', _item, {
        ...feedbackJson(3, type: 'improvement', isMine: true),
        'text': 'Scan QR codes too',
      });
      await tapAndSettle(tester, saveButton);

      final patch = backend.requests.lastWhere((r) => r.method == 'PATCH');
      expect(patch.url.path, _item);
      expect(jsonDecode(patch.body), {'type': 'improvement', 'text': 'Scan QR codes too'});
      expect(sheet, findsNothing);
      expect(find.text('Scan QR codes too'), findsOneWidget);
    });

    testWidgets('saving without changes sends nothing, and blank text cannot be saved', (tester) async {
      await open(tester);
      await tapAndSettle(tester, pencil);
      await tester.enterText(sheetField, '   ');
      await tester.pump();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);

      await tester.enterText(sheetField, 'Feedback 3 ');
      // The ✓ wakes up on the next frame.
      await tester.pump();
      await tapAndSettle(tester, saveButton);
      expect(sheet, findsNothing);
      expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    testWidgets('deletes it while there is no status', (tester) async {
      await open(tester);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, deleteButton);
      expect(find.text(l.deleteFeedbackTitle), findsOneWidget);
      backend.answerAt('DELETE', _item, {'number': 3});
      await tapAndSettle(tester, find.text('Delete').last);

      expect(backend.requests.last.method, 'DELETE');
      expect(backend.requests.last.url.path, _item);
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text('Feedback deleted.'), findsOneWidget);
    });

    testWidgets('has no 🗑 once there is a status', (tester) async {
      await open(tester, item: feedbackJson(3, isMine: true, status: 'planned'));
      await tapAndSettle(tester, pencil);
      expect(sheet, findsOneWidget);
      expect(deleteButton, findsNothing);
    });

    testWidgets('is told the feedback is kept when the admin set a status meanwhile', (tester) async {
      await open(tester);
      await tapAndSettle(tester, pencil);
      await tapAndSettle(tester, deleteButton);
      backend.failAt('DELETE', _item, status: 403, code: 'forbidden', details: {'field': 'status'});
      backend.answerAt('GET', _item, feedbackJson(3, isMine: true, status: 'planned'));
      backend.answerAt('GET', _comments, commentPageJson([]));
      await tapAndSettle(tester, find.text('Delete').last);

      expect(find.byType(FeedbackDetailScreen), findsOneWidget);
      expect(find.text(l.feedbackKept), findsOneWidget);
    });

    testWidgets('edits only "What went wrong?" of a Problem; its type stays', (tester) async {
      await open(tester, item: problemJson());
      await tapAndSettle(tester, pencil);
      expect(find.descendant(of: sheet, matching: find.text('Edit Problem')), findsOneWidget);
      expect(tester.widget<TextField>(sheetField).controller!.text, 'It crashes');

      // The Type box opens nothing.
      await tester.tap(find.bySemanticsLabel('Type'));
      await tester.pumpAndSettle();
      expect(find.text(feedbackTypeLabel(l, FeedbackType.idea)), findsNothing);

      await tester.enterText(sheetField, ' It crashes on save ');
      await tester.pump();
      backend.answerAt('PATCH', _item, problemJson(description: 'It crashes on save'));
      await tapAndSettle(tester, saveButton);
      expect(jsonDecode(backend.requests.lastWhere((r) => r.method == 'PATCH').body), {
        'description': 'It crashes on save',
      });
      expect(sheet, findsNothing);
      expect(find.text('It crashes on save'), findsOneWidget);
    });

    testWidgets('cannot save a Problem with "What went wrong?" cleared', (tester) async {
      await open(tester, item: problemJson());
      await tapAndSettle(tester, pencil);
      expect(saveEnabled(tester), isTrue);

      for (final blank in ['', '   ']) {
        await tester.enterText(sheetField, blank);
        await tester.pump();
        expect(find.descendant(of: sheet, matching: find.text('What went wrong?')), findsOneWidget);
        expect(saveEnabled(tester), isFalse, reason: '"$blank"');
        await tester.tap(saveButton);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
      }

      await tester.enterText(sheetField, 'Still crashes');
      await tester.pump();
      expect(saveEnabled(tester), isTrue);
      expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    });

    testWidgets('an older Problem without a description can be saved only with text', (tester) async {
      await open(tester, item: problemJson(description: null));
      await tapAndSettle(tester, pencil);
      expect(tester.widget<TextField>(sheetField).controller!.text, isEmpty);
      expect(saveEnabled(tester), isFalse);

      await tester.enterText(sheetField, 'It crashes');
      await tester.pump();
      expect(saveEnabled(tester), isTrue);
    });

    testWidgets('sees the blocked popup when blocked', (tester) async {
      await open(tester);
      await tapAndSettle(tester, pencil);
      await tester.enterText(sheetField, 'Edited');
      backend.failAt('PATCH', _item, status: 403, code: 'blocked', details: blockedDetails());
      await tapAndSettle(tester, saveButton);
      expect(find.byType(BlockedPopup), findsOneWidget);
      expect(find.text('Feedback 3'), findsOneWidget);
    });
  });

  group('the admin', () {
    testWidgets('opens it by tapping the card in their sheet, and may delete with a status', (tester) async {
      await open(tester, admin: true, item: feedbackJson(3, status: 'done'));
      await tapAndSettle(tester, pencil);
      expect(find.byType(AdminEditFeedbackSheet), findsOneWidget);
      await tapAndSettle(
        tester,
        find.descendant(of: find.byType(AdminEditFeedbackSheet), matching: find.text('Feedback 3')),
      );
      expect(find.byType(AdminEditFeedbackSheet), findsNothing);
      expect(sheet, findsOneWidget);
      expect(deleteButton, findsOneWidget);

      await tester.enterText(sheetField, 'Clearer words');
      backend.answerAt('PATCH', _item, {...feedbackJson(3, status: 'done'), 'text': 'Clearer words'});
      await tapAndSettle(tester, saveButton);
      final patch = backend.requests.lastWhere((r) => r.method == 'PATCH');
      expect(patch.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(patch.body), {'text': 'Clearer words'});
      expect(find.text('Clearer words'), findsOneWidget);
    });
  });

  for (final (name, item) in [
    ('Improvement', feedbackJson(3, type: 'improvement', isMine: true)),
    ('Problem', problemJson()),
  ]) {
    testWidgets('the $name emoji stays on one line, beside the type and the number', (tester) async {
      await open(tester, item: item, size: const Size(390, 844));
      await tapAndSettle(tester, pencil);
      final emoji = find.descendant(
        of: sheet,
        matching: find.text(feedbackTypeEmoji(FeedbackType.values.byName(item['type'] as String))),
      );
      expect(emoji, findsNWidgets(2));
      final label = tester.getRect(
        find.descendant(
          of: sheet,
          matching: find.text(feedbackTypeLabel(l, FeedbackType.values.byName(item['type'] as String))),
        ),
      );
      final number = tester.getRect(find.descendant(of: sheet, matching: find.text('#3')));
      // The emoji keeps its width, 6 before the type and 8 before the
      // number, and stays clear of "Type".
      expect(label.left - tester.getRect(emoji.at(0)).right, 6);
      expect(number.left - tester.getRect(emoji.at(1)).right, 8);
      expect(
        tester.getRect(emoji.at(0)).top,
        greaterThanOrEqualTo(tester.getRect(find.descendant(of: sheet, matching: find.text('Type'))).bottom),
      );
      expect(tester.getCenter(emoji.at(0)).dy, closeTo(label.center.dy, 3), reason: 'Type box');
      expect(tester.getCenter(emoji.at(1)).dy, closeTo(number.center.dy, 3), reason: 'card header');
    });
  }

  testWidgets('the sheet has Settings-11\'s layout on the refreshed grid', (tester) async {
    await open(tester, size: const Size(390, 844));
    await tapAndSettle(tester, pencil);

    // The type box: filled, radius 12, Figma's width, at least 56 high, centred.
    final typeMaterial = find.descendant(of: sheet, matching: find.byType(Material)).first;
    final typeBox = tester.getRect(typeMaterial);
    expect(typeBox.width, 185);
    expect(typeBox.height, greaterThanOrEqualTo(56));
    expect(typeBox.center.dx, 195);
    final shape = tester.widget<Material>(typeMaterial).shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(12));
    expect(tester.widget<Material>(typeMaterial).color, RefreshColors.field(tester.element(typeMaterial)));
    final label = tester.getRect(find.descendant(of: sheet, matching: find.text('Type')));
    expect(label.left - typeBox.left, 12);

    // The card: 24 from the sheet's sides, 16 under the type box, radius 16.
    final cardFinder = find
        .ancestor(of: find.descendant(of: sheet, matching: find.text('#3')), matching: find.byType(DecoratedBox))
        .first;
    final card = tester.getRect(cardFinder);
    expect(card.left, 24);
    expect(card.right, 390 - 24);
    expect(card.top - typeBox.bottom, 16);
    final decoration = tester.widget<DecoratedBox>(cardFinder).decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(16));
    final cardEmoji = tester.getRect(find.descendant(of: sheet, matching: find.text('💡')).last);
    expect(cardEmoji.left - card.left, 16);
    expect(tester.getTopLeft(sheetField).dx - card.left, 16);

    // Cancel and Save 48 high, 24 under the card.
    final cancel = tester.getRect(
      find.ancestor(of: find.descendant(of: sheet, matching: find.text('Cancel')), matching: find.byType(RefreshButton)),
    );
    expect(cancel.height, 48);
    expect(cancel.top - card.bottom, 24);
  });
}
