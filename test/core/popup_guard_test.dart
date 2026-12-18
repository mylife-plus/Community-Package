import 'dart:async';

import 'package:community_package/src/core/widgets/community_popups.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A sheet, dialog, menu or question never opens a second copy of itself:
/// not while it is open, and not while it slides or fades away (taps reach
/// the screen below then).
void main() {
  late BuildContext screen;

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            screen = context;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );
  }

  Widget body(String text) => Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.all(24),
      child: TextButton(onPressed: () => closePopup(context, text), child: Text(text)),
    ),
  );

  testWidgets('a sheet: no second copy while open or sliding away; another id may open over it', (tester) async {
    await start(tester);
    final first = showCommunitySheet<String>(screen, id: 'a', builder: (_) => body('A'));
    await tester.pumpAndSettle();
    expect(await showCommunitySheet<String>(screen, id: 'a', builder: (_) => body('A2')), isNull);
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    expect(find.text('A2'), findsNothing);

    // Another sheet opens over it.
    unawaited(showCommunitySheet<String>(screen, id: 'b', builder: (_) => body('B')));
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();

    // Closing: refused until it is gone, then allowed again.
    await tester.tap(find.text('A'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(isCommunityPopupOpen(screen, 'a'), isTrue);
    expect(await showCommunitySheet<String>(screen, id: 'a', builder: (_) => body('A3')), isNull);
    expect(await first, 'A');
    await tester.pumpAndSettle();
    expect(isCommunityPopupOpen(screen, 'a'), isFalse);
    unawaited(showCommunitySheet<String>(screen, id: 'a', builder: (_) => body('A4')));
    await tester.pumpAndSettle();
    expect(find.text('A4'), findsOneWidget);
  });

  testWidgets('a sheet closed by dragging or the barrier frees its id', (tester) async {
    await start(tester);
    unawaited(showCommunitySheet<String>(screen, id: 'a', builder: (_) => body('A')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsNothing);
    expect(isCommunityPopupOpen(screen, 'a'), isFalse);
  });

  testWidgets('two taps in one frame open one sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showCommunitySheet<void>(context, id: 'a', builder: (_) => body('A')),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.tap(find.text('open'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('a dialog: no second copy while open or fading away', (tester) async {
    await start(tester);
    unawaited(showCommunityDialog<String>(screen, id: 'd', builder: (_) => body('D')));
    await tester.pumpAndSettle();
    expect(await showCommunityDialog<String>(screen, id: 'd', builder: (_) => body('D2')), isNull);
    await tester.tap(find.text('D'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(await showCommunityDialog<String>(screen, id: 'd', builder: (_) => body('D3')), isNull);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    unawaited(showCommunityDialog<String>(screen, id: 'd', builder: (_) => body('D4')));
    await tester.pumpAndSettle();
    expect(find.text('D4'), findsOneWidget);
  });

  testWidgets('one question at a time: a second gives false', (tester) async {
    await start(tester);
    final first = showCommunityConfirm(screen, title: 'Delete?', confirmLabel: 'Delete', cancelLabel: 'Keep');
    await tester.pumpAndSettle();
    expect(await showCommunityConfirm(screen, title: 'Again?', confirmLabel: 'Yes', cancelLabel: 'No'), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Again?'), findsNothing);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await first, isTrue);
  });

  testWidgets('one menu at a time, also while it fades away', (tester) async {
    late BuildContext anchor;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              anchor = context;
              return const SizedBox(width: 40, height: 40);
            },
          ),
        ),
      ),
    );
    unawaited(showCommunityDropdown<String>(anchor, builder: (_) => body('M')));
    await tester.pumpAndSettle();
    expect(await showCommunityDropdown<String>(anchor, builder: (_) => body('M2')), isNull);
    await tester.tap(find.text('M'));
    await tester.pump();
    expect(await showCommunityDropdown<String>(anchor, builder: (_) => body('M3')), isNull);
    await tester.pumpAndSettle();
    unawaited(showCommunityDropdown<String>(anchor, builder: (_) => body('M4')));
    await tester.pumpAndSettle();
    expect(find.text('M4'), findsOneWidget);
  });
}
