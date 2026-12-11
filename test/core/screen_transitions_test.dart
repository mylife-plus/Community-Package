import 'dart:async';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/features/community_home/presentation/community_home_screen.dart';
import 'package:community_package/src/features/feedback_list/presentation/feedback_list_screen.dart';
import 'package:community_package/src/features/new_feedback/presentation/new_feedback_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

/// Every package screen slides in from the right and back out to the right,
/// on iOS and Android, from the host's Settings rows too.
void main() {
  const config = CommunityConfig(backendUrl: 'https://example.com', appId: 'inventory');
  late BuildContext context;
  late FakeBackend backend;

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(CommunityPackage.reset);

  Future<void> host(WidgetTester tester) async {
    backend = FakeBackend();
    await CommunityPackage.init(config);
    CommunityDependencies.register(
      config,
      adminTokenStore: MemoryAdminTokenStore(),
      httpClient: backend.client,
      anonIdSource: FakeAnonIdSource(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const Scaffold(body: Text('Settings'));
          },
        ),
      ),
    );
  }

  double left(WidgetTester tester, Finder screen) => tester.getTopLeft(screen).dx;

  /// [screen] starts at the right edge, moves left, and rests at 0.
  Future<void> expectSlideIn(WidgetTester tester, Finder screen) async {
    // The first frame builds the new screen offstage.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(left(tester, screen), greaterThan(760));
    await tester.pump(const Duration(milliseconds: 100));
    final early = left(tester, screen);
    await tester.pump(const Duration(milliseconds: 150));
    final later = left(tester, screen);
    expect(early, greaterThan(later));
    expect(later, greaterThan(0));
    await tester.pumpAndSettle();
    expect(left(tester, screen), 0);
  }

  /// [screen] moves right from 0 until it is gone.
  Future<void> expectSlideOut(WidgetTester tester, Finder screen) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final early = left(tester, screen);
    await tester.pump(const Duration(milliseconds: 150));
    final later = left(tester, screen);
    expect(early, greaterThan(0));
    expect(later, greaterThan(early));
    await tester.pump(const Duration(milliseconds: 500));
    expect(screen, findsNothing);
  }

  final variant = TargetPlatformVariant.only(TargetPlatform.android)..values.add(TargetPlatform.iOS);

  testWidgets('Community App and its screens slide in and out on the right', (tester) async {
    await host(tester);
    final home = find.byType(CommunityHomeScreen);
    final list = find.byType(FeedbackListScreen);

    unawaited(CommunityPackage.openCommunity(context));
    await expectSlideIn(tester, home);

    backend.answer(pageJson([1]));
    await tester.tap(find.text('Feedback'));
    await expectSlideIn(tester, list);

    await tester.tap(find.byTooltip('Back'));
    await expectSlideOut(tester, list);

    await tester.tap(find.byTooltip('Back'));
    await expectSlideOut(tester, home);
    expect(find.text('Settings'), findsOneWidget);
  }, variant: variant);

  testWidgets('Give feedback from the host slides New Feedback in and out on the right', (tester) async {
    await host(tester);
    final form = find.byType(NewFeedbackScreen);

    unawaited(CommunityPackage.openNewFeedback(context));
    await expectSlideIn(tester, form);

    await tester.tap(find.byTooltip('Back'));
    await expectSlideOut(tester, form);
  }, variant: variant);
}
