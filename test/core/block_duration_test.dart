import 'package:community_package/src/core/l10n/community_localizations.dart';
import 'package:community_package/src/core/utils/formatters.dart';
import 'package:community_package/src/core/widgets/notice_popup.dart';
import 'package:community_package/src/data/models/block_info.dart';
import 'package:community_package/src/data/models/moderation_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Blocked for <time left>": rounded up, in days from one day on, hours
/// under a day, minutes under an hour, with each language's plural forms.
void main() {
  final now = DateTime.utc(2026, 12, 18, 12);

  // Time left → the duration in each language.
  final cases = <(Duration, Map<String, String>)>[
    (
      const Duration(days: 2),
      {'en': '2 days', 'de': '2 Tage', 'es': '2 días', 'fr': '2 jours', 'pt': '2 dias'},
    ),
    (
      const Duration(hours: 24),
      {'en': '1 day', 'de': '1 Tag', 'es': '1 día', 'fr': '1 jour', 'pt': '1 dia'},
    ),
    (
      const Duration(days: 1, seconds: 1),
      {'en': '2 days', 'de': '2 Tage', 'es': '2 días', 'fr': '2 jours', 'pt': '2 dias'},
    ),
    // Rounds up to 24 hours: a whole day.
    (
      const Duration(hours: 23, minutes: 59),
      {'en': '1 day', 'de': '1 Tag', 'es': '1 día', 'fr': '1 jour', 'pt': '1 dia'},
    ),
    (
      const Duration(hours: 23, seconds: 1),
      {'en': '1 day', 'de': '1 Tag', 'es': '1 día', 'fr': '1 jour', 'pt': '1 dia'},
    ),
    (
      const Duration(hours: 23),
      {'en': '23 hours', 'de': '23 Stunden', 'es': '23 horas', 'fr': '23 heures', 'pt': '23 horas'},
    ),
    (
      const Duration(hours: 4, minutes: 1),
      {'en': '5 hours', 'de': '5 Stunden', 'es': '5 horas', 'fr': '5 heures', 'pt': '5 horas'},
    ),
    (
      const Duration(hours: 1),
      {'en': '1 hour', 'de': '1 Stunde', 'es': '1 hora', 'fr': '1 heure', 'pt': '1 hora'},
    ),
    (
      const Duration(minutes: 59, seconds: 1),
      {'en': '60 minutes', 'de': '60 Minuten', 'es': '60 minutos', 'fr': '60 minutes', 'pt': '60 minutos'},
    ),
    (
      const Duration(minutes: 1, seconds: 1),
      {'en': '2 minutes', 'de': '2 Minuten', 'es': '2 minutos', 'fr': '2 minutes', 'pt': '2 minutos'},
    ),
    (
      const Duration(minutes: 1),
      {'en': '1 minute', 'de': '1 Minute', 'es': '1 minuto', 'fr': '1 minute', 'pt': '1 minuto'},
    ),
    (
      const Duration(seconds: 20),
      {'en': '1 minute', 'de': '1 Minute', 'es': '1 minuto', 'fr': '1 minute', 'pt': '1 minuto'},
    ),
    // Ended while the popup was open: still at least a minute.
    (
      Duration.zero,
      {'en': '1 minute', 'de': '1 Minute', 'es': '1 minuto', 'fr': '1 minute', 'pt': '1 minuto'},
    ),
  ];

  const lead = {
    'en': 'Blocked for',
    'de': 'Gesperrt für',
    'es': 'Bloqueado durante',
    'fr': 'Bloqué pendant',
    'pt': 'Bloqueado por',
  };

  for (final (left, expected) in cases) {
    for (final MapEntry(key: code, value: text) in expected.entries) {
      test('$code, $left left: "${lead[code]} $text"', () {
        final l = CommunityLocalizations.forLocale(Locale(code));
        final duration = formatBlockLeft(l, now.add(left), now: now);
        expect(duration, text);
        expect(l.blockedFor(duration), '${lead[code]} $text');
      });
    }
  }

  test('a year-long block counts in days', () {
    final l = CommunityLocalizations.forLocale(const Locale('en'));
    expect(formatBlockLeft(l, now.add(const Duration(days: 365)), now: now), '365 days');
  });

  testWidgets('the popup: how long, then the exact local date and time on the line below', (tester) async {
    final until = now.add(const Duration(days: 2));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          CommunityLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: Scaffold(
          body: NoticePopup(
            now: now,
            notice: ModerationNotice(
              reason: BlockReason.hate,
              until: until,
              targetType: BlockTarget.comment,
              targetText: 'Rude words',
              feedbackNumber: 3,
            ),
          ),
        ),
      ),
    );
    final local = until.toLocal();
    final context = tester.element(find.byType(NoticePopup));
    final material = MaterialLocalizations.of(context);
    final time = material.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    final duration = find.text('Blocked for 2 days');
    final date = find.text('${material.formatFullDate(local)}, $time');
    expect(duration, findsOneWidget);
    expect(date, findsOneWidget);
    expect(tester.getTopLeft(date).dy, greaterThan(tester.getBottomLeft(duration).dy - 1));
    expect(find.textContaining('until'), findsNothing);
  });
}
