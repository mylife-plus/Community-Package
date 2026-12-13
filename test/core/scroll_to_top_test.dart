import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/widgets/scroll_to_top.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/localized_app.dart';

/// The screen is 844 high, so the list is a viewport of 844 over 100 rows
/// of 100.
const _rowHeight = 100.0;

Widget _list({ScrollController? controller, Key? key}) => ScrollToTop(
  child: ListView.builder(
    key: key,
    controller: controller,
    itemCount: 100,
    itemBuilder: (_, index) => SizedBox(
      height: _rowHeight,
      // A row of chips that scrolls sideways, inside the list.
      child: index == 20
          ? ListView(
              key: const ValueKey('chips'),
              scrollDirection: Axis.horizontal,
              children: [for (var i = 0; i < 20; i++) SizedBox(width: 100, child: Text('chip $i'))],
            )
          : Text('row $index'),
    ),
  ),
);

Finder get _button => find.descendant(of: find.byType(ScrollToTop), matching: find.byType(InkWell));

bool _shown(WidgetTester tester) {
  final opacity = tester.widget<AnimatedOpacity>(
    find.descendant(of: find.byType(ScrollToTop), matching: find.byType(AnimatedOpacity)),
  );
  final ignoring = tester.widget<IgnorePointer>(
    find.ancestor(of: _button, matching: find.byType(IgnorePointer)).first,
  );
  expect(ignoring.ignoring, opacity.opacity == 0, reason: 'taps only reach it while it shows');
  return opacity.opacity == 1;
}

void main() {
  testWidgets('shows after scrolling down and then up a little, and hides at the top', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpLocalized(tester, Scaffold(body: _list(controller: controller)));
    expect(_shown(tester), isFalse);

    controller.jumpTo(3000);
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse, reason: 'scrolling down keeps it hidden');

    controller.jumpTo(3000 - ScrollToTop.showAfterUp + 1);
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse, reason: 'not for a nudge');

    controller.jumpTo(3000 - ScrollToTop.showAfterUp);
    await tester.pumpAndSettle();
    expect(_shown(tester), isTrue);

    controller.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse);
  });

  testWidgets('scrolling down again hides it, so it does not sit on the cards', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpLocalized(tester, Scaffold(body: _list(controller: controller)));
    controller.jumpTo(3000);
    await tester.pump();
    controller.jumpTo(2900);
    await tester.pumpAndSettle();
    expect(_shown(tester), isTrue);

    controller.jumpTo(2900 + ScrollToTop.hideAfterDown);
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse);
  });

  testWidgets('stays hidden when the list is less than a screen down', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpLocalized(tester, Scaffold(body: _list(controller: controller)));
    controller.jumpTo(800);
    await tester.pump();
    controller.jumpTo(700);
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse);
  });

  testWidgets('a finger scrolling up shows it, and a tap scrolls smoothly to the top', (tester) async {
    await pumpLocalized(tester, Scaffold(body: _list()));
    await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(_shown(tester), isTrue);

    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final from = position.pixels;
    await tester.tap(_button);
    await tester.pump();
    await tester.pump(ScrollToTop.duration ~/ 2);
    expect(position.pixels, inExclusiveRange(0, from), reason: 'on its way up, not a jump');
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    expect(_shown(tester), isFalse);
  });

  testWidgets('a row of chips scrolling sideways does not show it', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpLocalized(tester, Scaffold(body: _list(controller: controller)));
    controller.jumpTo(1500);
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('chips')), const Offset(300, 0));
    await tester.drag(find.byKey(const ValueKey('chips')), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse);
  });

  testWidgets('a list that takes its place starts with it hidden', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpLocalized(tester, Scaffold(body: _list(controller: controller, key: const ValueKey('a'))));
    controller.jumpTo(3000);
    await tester.pump();
    controller.jumpTo(2900);
    await tester.pumpAndSettle();
    expect(_shown(tester), isTrue);

    // Another tab, or the list again after a reload.
    await pumpLocalized(tester, Scaffold(body: _list(key: const ValueKey('b'))));
    await tester.pumpAndSettle();
    expect(_shown(tester), isFalse);
  });

  testWidgets('a round 48 button, 16 from the right and the bottom', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpLocalized(tester, Scaffold(body: _list(controller: controller)));
    controller.jumpTo(3000);
    await tester.pump();
    controller.jumpTo(2900);
    await tester.pumpAndSettle();
    final box = tester.getRect(_button);
    expect(box.size, const Size.square(ScrollToTop.size));
    expect(box.right, 390 - ScrollToTop.margin);
    expect(box.bottom, 844 - ScrollToTop.margin);
    final material = tester.widget<Material>(
      find.ancestor(of: _button, matching: find.byType(Material)).first,
    );
    expect(material.shape, isA<CircleBorder>());
  });

  for (final code in communityLanguages) {
    testWidgets('$code: it has a label for screen readers and a tooltip', (tester) async {
      await pumpLocalized(tester, Scaffold(body: _list()), locale: code);
      final label = CommunityLocalizations.of(tester.element(find.byType(ScrollToTop))).backToTop;
      expect(label, isNotEmpty);
      expect(find.byTooltip(label), findsOneWidget);
    });
  }
}
