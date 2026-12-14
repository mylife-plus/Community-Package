import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/core/utils/formatters.dart';
import 'package:community_package/src/core/theme/refresh_style.dart';
import 'package:community_package/src/core/widgets/daily_limit_popup.dart';
import 'package:community_package/src/core/widgets/refresh_buttons.dart';
import 'package:community_package/src/data/models/daily_limit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The body of the backend's `daily_limit` refusal.
Map<String, dynamic> dailyLimitBody({Object? limit = 5, Object? nextAt = '2026-12-14T13:30:00.000Z'}) => {
  'error': {
    'code': 'daily_limit',
    'message': 'You can post 5 times in 24 hours',
    'details': {'limit': limit, 'nextAt': nextAt},
  },
};

void main() {
  final en = CommunityLocalizations.forLocale(const Locale('en'));

  group('the daily_limit error', () {
    test('is its own type, with the limit and when the next post fits', () {
      final error = AppError.fromResponse(429, dailyLimitBody());
      expect(error.type, AppErrorType.dailyLimit);
      expect(dailyLimitOf(error), DailyLimit(limit: 5, nextAt: DateTime.utc(2026, 12, 14, 13, 30)));
    });

    test('unreadable details, or another error, have no daily limit', () {
      for (final body in [
        dailyLimitBody(limit: null),
        dailyLimitBody(limit: '5'),
        dailyLimitBody(limit: 0),
        dailyLimitBody(nextAt: null),
        dailyLimitBody(nextAt: 'soon'),
        {'error': {'code': 'daily_limit', 'message': 'x'}},
      ]) {
        expect(dailyLimitOf(AppError.fromResponse(429, body)), isNull, reason: '$body');
      }
      expect(dailyLimitOf(AppError.fromResponse(429, {'error': {'code': 'rate_limited', 'message': 'x'}})), isNull);
      expect(dailyLimitOf(const AppError(AppErrorType.network)), isNull);
    });

    test('without readable details it reads like the per-minute limit', () {
      expect(errorMessage(en, const AppError(AppErrorType.dailyLimit, code: 'daily_limit')), 'Too many posts. Try again soon.');
    });
  });

  test('the message in all five languages, today or tomorrow, with the plural', () {
    String text(String lang, int limit, {bool tomorrow = false}) =>
        CommunityLocalizations.forLocale(Locale(lang)).dailyLimitReached(limit, '14:30', tomorrow: tomorrow);
    expect(text('en', 5), "You've reached today's limit of 5 posts. You can post again today at 14:30.");
    expect(text('de', 5), 'Du hast das Tageslimit von 5 Beiträgen erreicht. Du kannst heute um 14:30 wieder posten.');
    expect(text('es', 5), 'Has alcanzado el límite diario de 5 publicaciones. Podrás volver a publicar hoy a las 14:30.');
    expect(
      text('fr', 5),
      'Vous avez atteint la limite quotidienne de 5 publications. Vous pourrez publier de nouveau aujourd’hui à 14:30.',
    );
    expect(text('pt', 5), 'Atingiu o limite diário de 5 publicações. Pode voltar a publicar hoje às 14:30.');

    expect(text('en', 5, tomorrow: true), "You've reached today's limit of 5 posts. You can post again tomorrow at 14:30.");
    expect(
      text('de', 5, tomorrow: true),
      'Du hast das Tageslimit von 5 Beiträgen erreicht. Du kannst morgen um 14:30 wieder posten.',
    );
    expect(
      text('es', 5, tomorrow: true),
      'Has alcanzado el límite diario de 5 publicaciones. Podrás volver a publicar mañana a las 14:30.',
    );
    expect(
      text('fr', 5, tomorrow: true),
      'Vous avez atteint la limite quotidienne de 5 publications. Vous pourrez publier de nouveau demain à 14:30.',
    );
    expect(text('pt', 5, tomorrow: true), 'Atingiu o limite diário de 5 publicações. Pode voltar a publicar amanhã às 14:30.');

    expect(text('en', 1), "You've reached today's limit of 1 post. You can post again today at 14:30.");
    expect(text('de', 1), contains('von 1 Beitrag erreicht'));
    expect(text('es', 1), contains('de 1 publicación.'));
    expect(text('fr', 1), contains('de 1 publication.'));
    expect(text('pt', 1), contains('de 1 publicação.'));
  });

  group('tomorrow or today, by the phone\'s date', () {
    test('a time on the next date is tomorrow, even just after midnight', () {
      expect(DailyLimitPopup.isTomorrow(DateTime(2026, 12, 15, 7), DateTime(2026, 12, 14, 20)), isTrue);
      expect(DailyLimitPopup.isTomorrow(DateTime(2026, 12, 15, 0, 1), DateTime(2026, 12, 14, 23, 59)), isTrue);
      expect(DailyLimitPopup.isTomorrow(DateTime(2027, 1, 1, 6), DateTime(2026, 12, 31, 22)), isTrue);
      expect(DailyLimitPopup.isTomorrow(DateTime(2026, 3, 1, 6), DateTime(2026, 2, 28, 22)), isTrue);
    });

    test('a time later on the same date is today', () {
      expect(DailyLimitPopup.isTomorrow(DateTime(2026, 12, 14, 14, 30), DateTime(2026, 12, 14, 8)), isFalse);
      expect(DailyLimitPopup.isTomorrow(DateTime(2026, 12, 14, 23, 59), DateTime(2026, 12, 14)), isFalse);
    });

    test('a time already past on the phone (its clock runs ahead) still reads as today', () {
      expect(DailyLimitPopup.isTomorrow(DateTime(2026, 12, 14, 23), DateTime(2026, 12, 15, 1)), isFalse);
    });

    test('UTC times are compared in the phone\'s time zone', () {
      expect(
        DailyLimitPopup.isTomorrow(DateTime(2026, 12, 15, 7).toUtc(), DateTime(2026, 12, 14, 20).toUtc()),
        isTrue,
      );
      expect(
        DailyLimitPopup.isTomorrow(DateTime(2026, 12, 14, 14, 30).toUtc(), DateTime(2026, 12, 14, 8).toUtc()),
        isFalse,
      );
    });
  });

  group('the popup', () {
    final nextAt = DateTime.utc(2026, 12, 14, 13, 30);
    final local = nextAt.toLocal();
    // The phone's midnight at the start of that day, and a minute before it.
    final startOfDay = DateTime(local.year, local.month, local.day);
    final dayBefore = startOfDay.subtract(const Duration(minutes: 1));
    String two(int n) => n.toString().padLeft(2, '0');

    Future<void> openPopup(WidgetTester tester, {required bool use24Hour, ThemeData? theme, DateTime? now}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates: const [CommunityLocalizations.delegate],
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24Hour), child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDailyLimitFor(context, AppError.fromResponse(429, dailyLimitBody()), now: now),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('says when the next post fits, in the phone\'s time and 24-hour setting', (tester) async {
      await openPopup(tester, use24Hour: true, now: startOfDay);
      expect(
        find.text(
          "You've reached today's limit of 5 posts. You can post again today at ${two(local.hour)}:${two(local.minute)}.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('a 12-hour phone gets the time with AM or PM', (tester) async {
      await openPopup(tester, use24Hour: false, now: startOfDay);
      final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
      final period = local.hour < 12 ? 'AM' : 'PM';
      expect(
        find.text("You've reached today's limit of 5 posts. You can post again today at $hour:${two(local.minute)} $period."),
        findsOneWidget,
      );
    });

    testWidgets('says tomorrow when the next post fits on the phone\'s next day', (tester) async {
      await openPopup(tester, use24Hour: true, now: dayBefore);
      expect(
        find.text(
          "You've reached today's limit of 5 posts. You can post again tomorrow at ${two(local.hour)}:${two(local.minute)}.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('without a set time it goes by the phone\'s clock', (tester) async {
      final next = DateTime.now().add(const Duration(days: 1));
      final sevenTomorrow = DateTime(next.year, next.month, next.day, 7);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [CommunityLocalizations.delegate],
          home: DailyLimitPopup(limit: DailyLimit(limit: 5, nextAt: sevenTomorrow.toUtc())),
        ),
      );
      expect(find.textContaining('You can post again tomorrow at'), findsOneWidget);
    });

    testWidgets('has one filled OK, which closes it', (tester) async {
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        await openPopup(tester, use24Hour: true, theme: theme);
        final ok = find.ancestor(of: find.text('OK'), matching: find.byType(RefreshButton));
        expect(tester.widget<RefreshButton>(ok).kind, RefreshButtonKind.primary);
        expect(find.byType(RefreshButton), findsOneWidget);
        final dialog = tester.widget<Dialog>(find.byType(Dialog));
        expect(dialog.backgroundColor, RefreshColors.sheet(tester.element(find.byType(DailyLimitPopup))));

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.byType(DailyLimitPopup), findsNothing);
      }
    });

    testWidgets('other errors show nothing and leave the message to the caller', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final context = tester.element(find.byType(SizedBox));
      expect(await showDailyLimitFor(context, const AppError(AppErrorType.rateLimited, code: 'rate_limited')), isFalse);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    });
  });
}
