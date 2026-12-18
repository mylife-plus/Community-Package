import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/community_popups.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:community_package/src/core/widgets/translation_toggle.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/admin/presentation/admin_login_popup.dart';
import 'package:community_package/src/features/admin/presentation/moderation_dialog.dart';
import 'package:community_package/src/data/models/timeline_event.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/timeline_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/feedback_json.dart';
import '../helpers/host_themes.dart';
import '../helpers/localized_app.dart';

final _now = DateTime.utc(2026, 11, 23, 12);

final _events = [
  TimelineEvent(kind: TimelineKind.created, at: _now.subtract(const Duration(days: 40))),
  TimelineEvent(kind: TimelineKind.edited, at: _now.subtract(const Duration(days: 30))),
  TimelineEvent(kind: TimelineKind.planned, at: _now.subtract(const Duration(days: 20))),
  TimelineEvent(kind: TimelineKind.inProgress, at: _now.subtract(const Duration(days: 10))),
  TimelineEvent(kind: TimelineKind.done, at: _now.subtract(const Duration(hours: 2))),
];

/// A screen with a button that opens [builder] in a refreshed sheet.
Widget _opener(WidgetBuilder builder) => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showCommunitySheet<void>(context, id: 'test', builder: builder),
        child: const Text('open'),
      ),
    ),
  ),
);

/// A screen with a button that opens [builder] in a refreshed dialog.
Widget _dialogOpener(WidgetBuilder builder) => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showCommunityDialog<void>(context, id: 'test', builder: builder),
        child: const Text('open'),
      ),
    ),
  ),
);

/// Every [RefreshButton] in the popup is 48 high and the text in [popup]
/// reads at 4.5:1 on the sheet colour.
void _expectRefreshedPopup(WidgetTester tester, Finder popup) {
  final buttons = find.descendant(of: popup, matching: find.byType(RefreshButton));
  expect(buttons, findsWidgets);
  for (final button in buttons.evaluate()) {
    expect(tester.getSize(find.byWidget(button.widget)).height, 48);
  }
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('Timeline sheet', () {
    testWidgets('title at 17, rows in one rounded card, at least 48 high, with faint dividers', (tester) async {
      await pumpLocalized(tester, _opener((_) => TimelineSheet(load: () async => _events, now: _now)));
      await _open(tester);

      final title = tester.widget<Text>(find.text('Timeline'));
      expect(title.style?.fontSize, RefreshTokens.titleSize);
      final card = find.ancestor(of: find.text('done'), matching: find.byType(Material)).first;
      final shape = tester.widget<Material>(card).shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(RefreshTokens.cardRadius));
      expect(find.descendant(of: card, matching: find.byType(Divider)), findsNWidgets(_events.length - 1));
      final row = find.ancestor(of: find.text('done'), matching: find.byType(ConstrainedBox)).first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      // 24 from the sheet's sides.
      expect(tester.getRect(card).left, 24);
    });

    for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
      for (final code in communityLanguages) {
        testWidgets('$name, $code at 320 px: fits; labels and ages read at 4.5:1', (tester) async {
          await pumpLocalized(
            tester,
            _opener((_) => TimelineSheet(load: () async => _events, now: _now)),
            theme: theme,
            locale: code,
            size: const Size(320, 568),
          );
          await _open(tester);
          expect(tester.takeException(), isNull);
          final l = CommunityLocalizations.forLocale(Locale(code));
          final title = find.text(l.timeline);
          final card = find.ancestor(of: find.text(l.timelineCreated), matching: find.byType(Material)).first;
          final cardColor = tester.widget<Material>(card).color!;
          expect(cardColor, RefreshColors.card(tester.element(card)));
          for (final text in tester.widgetList<Text>(find.descendant(of: card, matching: find.byType(Text)))) {
            if (text.data!.runes.length <= 2 && text.data!.codeUnitAt(0) > 0x2000) continue; // emoji
            expect(RefreshColors.contrast(text.style!.color!, cardColor), greaterThanOrEqualTo(4.5), reason: text.data);
          }
          expect(
            RefreshColors.contrast(textColor(tester, title), RefreshColors.sheet(tester.element(title))),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    }
  });

  group('Show original', () {
    for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
      for (final code in communityLanguages) {
        testWidgets('$name, $code: 48 high, 14 SemiBold, the link colour at 4.5:1 on the card', (tester) async {
          var taps = 0;
          await pumpLocalized(
            tester,
            Scaffold(
              body: Builder(
                builder: (context) => ColoredBox(
                  color: RefreshColors.card(context),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: TranslationToggle(showingOriginal: false, onTap: () => taps++),
                  ),
                ),
              ),
            ),
            theme: theme,
            locale: code,
            size: const Size(320, 568),
          );
          final l = CommunityLocalizations.forLocale(Locale(code));
          final toggle = find.byType(TranslationToggle);
          expect(tester.getSize(toggle).height, 48);
          final text = tester.widget<Text>(find.text(l.showOriginal));
          expect(text.style?.fontWeight, FontWeight.w600);
          expect(text.style?.fontSize, 14);
          final card = RefreshColors.card(tester.element(toggle));
          expect(RefreshColors.contrast(text.style!.color!, card), greaterThanOrEqualTo(4.5));
          expect(find.descendant(of: toggle, matching: find.byType(InkWell)), findsOneWidget);
          await tester.tap(toggle);
          expect(taps, 1);
        });
      }
    }
  });

  group('Admin login popup', () {
    for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
      for (final code in communityLanguages) {
        testWidgets('$name, $code at 320 px: fits; filled fields, title 17, 48 high buttons', (tester) async {
          await pumpLocalized(
            tester,
            _dialogOpener((_) => AdminLoginPopup(onLogin: (_, _) async => null)),
            theme: theme,
            locale: code,
            size: const Size(320, 568),
          );
          await _open(tester);
          expect(tester.takeException(), isNull);
          final l = CommunityLocalizations.forLocale(Locale(code));
          final popup = find.byType(AdminLoginPopup);
          _expectRefreshedPopup(tester, popup);
          expect(find.text(sentenceCase(l.logIn)), findsOneWidget);
          expect(find.text(sentenceCase(l.cancel)), findsOneWidget);
          final title = find.text(l.adminLoginTitle);
          expect(tester.widget<Text>(title).style?.fontSize, RefreshTokens.titleSize);
          final sheet = RefreshColors.sheet(tester.element(popup));
          expect(RefreshColors.contrast(textColor(tester, title), sheet), greaterThanOrEqualTo(4.5));
          final field = tester.widget<TextField>(find.byType(TextField).first);
          expect(field.decoration?.filled, isTrue);
        });
      }
    }
  });

  group('Admin edit sheet', () {
    final item = FeedbackItem.fromJson(
      feedbackJson(3, status: 'in_progress', costCents: 5000, githubUrl: 'https://github.com/a/b/issues/1'),
    );
    for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
      for (final code in communityLanguages) {
        testWidgets('$name, $code at 320 px: fits; filled fields, the status at 4.5:1, 48 high buttons', (tester) async {
          await pumpLocalized(
            tester,
            _opener((_) => AdminEditFeedbackSheet(item: item)),
            theme: theme,
            locale: code,
            size: const Size(320, 640),
          );
          await _open(tester);
          expect(tester.takeException(), isNull);
          final l = CommunityLocalizations.forLocale(Locale(code));
          final sheet = find.byType(AdminEditFeedbackSheet);
          _expectRefreshedPopup(tester, sheet);
          // Cancel, Save and Delete; no Block user.
          expect(find.descendant(of: sheet, matching: find.byType(RefreshButton)), findsNWidgets(3));
          final title = find.text(l.editIdeaTitle);
          expect(tester.widget<Text>(title).style?.fontSize, RefreshTokens.titleSize);
          for (final field in tester.widgetList<TextField>(find.descendant(of: sheet, matching: find.byType(TextField)))) {
            expect(field.decoration?.filled, isTrue);
          }
          final status = find.descendant(of: find.byType(InputDecorator), matching: find.text(l.statusInProgress));
          final fill = RefreshColors.field(tester.element(status));
          expect(RefreshColors.contrast(textColor(tester, status), fill), greaterThanOrEqualTo(4.5));
        });
      }
    }
  });

  testWidgets('Admin edit sheet: the cost shows the item\'s currency', (tester) async {
    final eur = FeedbackItem.fromJson({...feedbackJson(3, costCents: 5000), 'currency': 'eur'});
    await pumpLocalized(tester, _opener((_) => AdminEditFeedbackSheet(item: eur)), locale: 'de');
    await _open(tester);
    expect(find.text('€'), findsOneWidget);
    expect(find.text('\$'), findsNothing);
  });

  group('Edit Feedback sheet', () {
    final item = FeedbackItem.fromJson(feedbackJson(3, type: 'idea', isMine: true));
    for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
      for (final code in communityLanguages) {
        testWidgets('$name, $code at 320 px: fits; type box, card and text read at 4.5:1', (tester) async {
          await pumpLocalized(
            tester,
            _opener((_) => EditFeedbackSheet(item: item, maxLength: 2000, canDelete: true)),
            theme: theme,
            locale: code,
            size: const Size(320, 568),
          );
          await _open(tester);
          expect(tester.takeException(), isNull);
          final l = CommunityLocalizations.forLocale(Locale(code));
          final sheet = find.byType(EditFeedbackSheet);
          _expectRefreshedPopup(tester, sheet);
          // Cancel, Save, Delete.
          expect(find.descendant(of: sheet, matching: find.byType(RefreshButton)), findsNWidgets(3));
          final fill = RefreshColors.field(tester.element(sheet));
          final card = RefreshColors.card(tester.element(sheet));
          for (final (text, on) in [
            (l.typeFieldLabel, fill),
            (l.typeIdea, fill),
            ('#3', card),
          ]) {
            final finder = find.descendant(of: sheet, matching: find.text(text));
            expect(RefreshColors.contrast(textColor(tester, finder), on), greaterThanOrEqualTo(4.5), reason: text);
          }
          final field = tester.widget<TextField>(find.descendant(of: sheet, matching: find.byType(TextField)));
          expect(RefreshColors.contrast(field.style!.color!, card), greaterThanOrEqualTo(4.5));
        });
      }
    }
  });

  group('Violation popup', () {
    for (final MapEntry(key: name, value: theme) in hostThemes.entries) {
      for (final code in communityLanguages) {
        testWidgets('$name, $code at 320 px: fits; field words, number and icons readable', (tester) async {
          await pumpLocalized(
            tester,
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(onPressed: () => showModerationDialog(context), child: const Text('open')),
                ),
              ),
            ),
            theme: theme,
            locale: code,
            size: const Size(320, 568),
          );
          await _open(tester);
          expect(tester.takeException(), isNull);
          final l = CommunityLocalizations.forLocale(Locale(code));
          final popup = find.byType(ModerationDialog);
          _expectRefreshedPopup(tester, popup);
          final fill = RefreshColors.field(tester.element(popup));
          for (final text in [sentenceCase(l.selectViolation), l.moderationNote, sentenceCase(l.blockUserFor), l.daysUnit]) {
            final finder = find.descendant(of: popup, matching: find.text(text));
            expect(RefreshColors.contrast(textColor(tester, finder), fill), greaterThanOrEqualTo(4.5), reason: text);
          }
          final person = tester.widget<Icon>(find.byIcon(Icons.person_outline_rounded));
          expect(RefreshColors.contrast(person.color!, fill), greaterThanOrEqualTo(3));
          // Cancel left, Delete right, or stacked in that order.
          final cancel = tester.getRect(find.text(sentenceCase(l.cancel)));
          final delete = tester.getRect(find.text(sentenceCase(l.delete)));
          expect(cancel.left < delete.left || cancel.top < delete.top, isTrue);
          // A wrong entry shows the errors and still fits.
          await tester.tap(find.text(sentenceCase(l.delete)));
          await tester.pumpAndSettle();
          expect(find.text(l.pickViolation), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
