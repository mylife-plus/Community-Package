import 'dart:async';
import 'dart:io';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/di/community_dependencies.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_anon_id_source.dart';
import '../helpers/fake_backend.dart';

CommunityLocalizations _ourTitle(CommunityLocalizations labels, Locale locale) =>
    labels.copyWith(communityTitle: 'Our Community');

CommunityLocalizations _germanOnly(CommunityLocalizations labels, Locale locale) =>
    locale.languageCode == 'de' ? labels.copyWith(communityTitle: 'Unsere Community') : labels;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(CommunityPackage.reset);

  /// Opens the Community App screen with [overrides], in [locale] with or
  /// without the package's delegate.
  Future<void> openCommunity(
    WidgetTester tester,
    CommunityLabelOverrides? overrides, {
    Locale locale = const Locale('en'),
    bool withDelegate = false,
  }) async {
    final config = CommunityConfig(
      backendUrl: 'https://example.com',
      appId: 'spacetime',
      labelOverrides: overrides,
    );
    await CommunityPackage.init(config);
    CommunityDependencies.register(
      config,
      adminTokenStore: MemoryAdminTokenStore(),
      httpClient: FakeBackend().client,
      anonIdSource: FakeAnonIdSource(),
    );
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('de')],
        localizationsDelegates: [
          if (withDelegate) CommunityLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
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

  testWidgets('without overrides the package shows its own labels', (tester) async {
    await openCommunity(tester, null);

    expect(find.text('Community App'), findsOneWidget);
  });

  testWidgets('an override shows on the screens of an app without the delegate', (tester) async {
    await openCommunity(tester, _ourTitle);

    expect(find.text('Our Community'), findsOneWidget);
    expect(find.text('Community App'), findsNothing);
    // Labels that were not overridden stay as they are.
    expect(find.text('all Feedback'), findsOneWidget);
  });

  testWidgets('an override shows with the delegate too', (tester) async {
    await openCommunity(tester, _ourTitle, locale: const Locale('de'), withDelegate: true);

    expect(find.text('Our Community'), findsOneWidget);
    expect(find.text('alles Feedback'), findsOneWidget);
  });

  testWidgets('an override can change one language only', (tester) async {
    await openCommunity(tester, _germanOnly, locale: const Locale('de'), withDelegate: true);
    expect(find.text('Unsere Community'), findsOneWidget);

    CommunityPackage.reset();
    await tester.pumpWidget(const SizedBox());
    await openCommunity(tester, _germanOnly, withDelegate: true);
    expect(find.text('Community App'), findsOneWidget);
    expect(find.text('Unsere Community'), findsNothing);
  });

  testWidgets('a new init replaces the overrides, and reset removes them', (tester) async {
    late CommunityLocalizations labels;
    Widget app() => MaterialApp(
      home: Builder(
        builder: (c) {
          labels = CommunityLocalizations.of(c);
          return const SizedBox();
        },
      ),
    );

    await CommunityPackage.init(
      const CommunityConfig(backendUrl: 'https://example.com', appId: 'money', labelOverrides: _ourTitle),
    );
    await tester.pumpWidget(app());
    expect(labels.communityTitle, 'Our Community');

    await CommunityPackage.init(const CommunityConfig(backendUrl: 'https://example.com', appId: 'money'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    expect(labels.communityTitle, 'Community App');

    await CommunityPackage.init(
      const CommunityConfig(backendUrl: 'https://example.com', appId: 'money', labelOverrides: _ourTitle),
    );
    CommunityPackage.reset();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    expect(labels.communityTitle, 'Community App');
  });

  testWidgets('the host function runs once per locale, not on every build', (tester) async {
    var calls = 0;
    await CommunityPackage.init(
      CommunityConfig(
        backendUrl: 'https://example.com',
        appId: 'money',
        labelOverrides: (labels, locale) {
          calls++;
          return labels;
        },
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(i),
          home: Builder(
            builder: (c) {
              CommunityLocalizations.of(c);
              return const SizedBox();
            },
          ),
        ),
      );
    }

    expect(calls, 1);
  });

  group('copyWith', () {
    const en = CommunityLocalizations.forLocale;

    test('replaces texts, functions and lists', () {
      final base = en(const Locale('en'));
      final copy = base.copyWith(
        cancel: 'stop',
        daysAgo: (days) => '$days days back',
        monthNames: const ['Jan'],
      );

      expect(copy.cancel, 'stop');
      expect(copy.daysAgo(3), '3 days back');
      expect(copy.monthNames, ['Jan']);
      expect(copy.submit, base.submit);
      expect(copy.hoursAgo(2), base.hoursAgo(2));
    });

    test('without arguments keeps every label', () {
      final base = en(const Locale('de'));
      final copy = base.copyWith();

      expect(copy.communityTitle, base.communityTitle);
      expect(copy.monthNames, same(base.monthNames));
      expect(copy.daysAgo, same(base.daysAgo));
    });

    // The compiler checks that copyWith passes every field, but not that it
    // passes each one from its own parameter. Read the source to be sure.
    test('passes every label from its own parameter', () {
      final source = File('lib/src/core/l10n/community_localizations.dart').readAsStringSync();
      final classBody = source.substring(
        source.indexOf('class CommunityLocalizations {'),
        source.indexOf('class _CommunityLocalizationsDelegate'),
      );
      final fields = RegExp(r'^  final .+ (\w+);$', multiLine: true)
          .allMatches(classBody)
          .map((m) => m.group(1)!)
          .toList();

      expect(fields, hasLength(greaterThan(200)));
      for (final field in fields) {
        expect(classBody, contains('    $field: $field ?? this.$field,\n'), reason: field);
        expect(classBody, matches(RegExp('^    .+\\? $field,\$', multiLine: true)), reason: field);
      }
    });
  });
}
