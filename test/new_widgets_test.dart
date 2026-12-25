import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepali_calendar_kit/nepali_calendar_kit.dart';

Widget _app(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('converter works both ways and rejects bad dates',
      (tester) async {
    await tester.pumpWidget(
      _app(const NepaliDateConverter(initialDate: NepaliDate(2082))),
    );
    expect(find.text('2025-04-14 AD'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '2083-01-01');
    await tester.pump();
    expect(find.text('2026-04-14 AD'), findsOneWidget);

    await tester.tap(find.text('AD → BS'));
    await tester.pumpAndSettle();
    expect(find.text('2083-01-01 BS'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '2026-02-31');
    await tester.pumpAndSettle();
    expect(find.text('Invalid or unsupported date'), findsOneWidget);
  });

  testWidgets('upcoming events skip the past and count days', (tester) async {
    await tester.pumpWidget(
      _app(
        NepaliUpcomingEvents(
          from: const NepaliDate(2082),
          events: {
            const NepaliDate(2082, 1, 6): const [CalendarEvent(title: 'Later')],
            const NepaliDate(2082): const [CalendarEvent(title: 'New Year')],
            const NepaliDate(2081, 12, 30): const [
              CalendarEvent(title: 'Past')
            ],
          },
        ),
      ),
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('5 days left'), findsOneWidget);
    expect(find.text('Past'), findsNothing);
  });

  testWidgets('year view shows every month and reports taps', (tester) async {
    NepaliDate? tapped;
    await tester.pumpWidget(
      _app(NepaliYearView(year: 2083, onMonthTap: (d) => tapped = d)),
    );
    for (final name in NepaliDateNames.monthsEn) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('Baisakh'));
    expect(tapped, const NepaliDate(2083));
  });

  testWidgets('calendar shows tithi', (tester) async {
    await tester.pumpWidget(
      _app(
          const NepaliCalendar(initialDate: NepaliDate(2083), showTithi: true)),
    );
    expect(find.text('Purnima'), findsOneWidget);
  });
}
