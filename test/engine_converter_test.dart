import 'package:flutter_test/flutter_test.dart';
import 'package:nepali_calendar_kit/src/engine/bs_calendar_data.dart';
import 'package:nepali_calendar_kit/src/engine/nepali_date.dart';

void main() {
  tearDown(() => BsCalendarData.includeExperimental = false);

  group('Verified tier (default)', () {
    test('range is 1969-2250', () {
      expect(BsCalendarData.minYear, 1969);
      expect(BsCalendarData.maxYear, 2250);
    });

    test('table is structurally sound', () {
      expect(BsCalendarData.validate(), isEmpty);
    });

    test('every date round-trips BS→AD→BS', () {
      for (var y = BsCalendarData.minYear; y <= BsCalendarData.maxYear; y++) {
        for (var m = 1; m <= 12; m++) {
          final dim = BsCalendarData.daysInMonth(y, m);
          for (var d = 1; d <= dim; d++) {
            final back =
                NepaliDate.fromDateTime(NepaliDate(y, m, d).toDateTime());
            expect([back.year, back.month, back.day], [y, m, d]);
          }
        }
      }
    });

    test('known real anchors', () {
      final a = const NepaliDate(2080, 1, 1).toDateTime();
      expect([a.year, a.month, a.day], [2023, 4, 14]);
      final quake = const NepaliDate(2072, 1, 12).toDateTime();
      expect([quake.year, quake.month, quake.day], [2015, 4, 25]);
      final anchor = const NepaliDate(1970, 1, 1).toDateTime();
      expect([anchor.year, anchor.month, anchor.day], [1913, 4, 13]);
    });

    test('2082 and 2083 match the official Rashtriya Panchangam', () {
      // Read from the calendars published at https://npns.gov.np/.
      const official = [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30];
      expect(BsCalendarData.data[2082], official);
      expect(BsCalendarData.data[2083], official);
      final next = const NepaliDate(2084, 1, 1).toDateTime();
      expect([next.year, next.month, next.day], [2027, 4, 14]);
    });

    test('recorded historical events', () {
      // Gorkhapatra renamed, Monday.
      final rename = const NepaliDate(1983, 2, 4).toDateTime();
      expect([rename.year, rename.month, rename.day], [1926, 5, 17]);
      // Great Nepal-Bihar earthquake, Monday.
      final quake1934 = const NepaliDate(1990, 10, 2).toDateTime();
      expect([quake1934.year, quake1934.month, quake1934.day], [1934, 1, 15]);
    });

    test('pre-1969 throws while experimental is off', () {
      expect(
          () => const NepaliDate(1950, 1, 1).toDateTime(), throwsArgumentError);
    });
  });

  group('Experimental tier (opt-in)', () {
    setUp(() => BsCalendarData.includeExperimental = true);

    test('enabling extends the floor to 1898', () {
      expect(BsCalendarData.minYear, 1898);
    });

    test('modern anchors stay correct with experimental on', () {
      final a = const NepaliDate(2080, 1, 1).toDateTime();
      expect([a.year, a.month, a.day], [2023, 4, 14]);
    });

    // Round-trips pass even with mislabelled years, so pin real dates too.
    test('pre-1969 dates match recorded historical events', () {
      final events = <(NepaliDate, DateTime)>[
        // Devkota born, Friday (the old table was a day early here).
        (const NepaliDate(1966, 7, 27), DateTime(1909, 11, 12)),
        // First Gorkhapatra, Monday.
        (const NepaliDate(1958, 1, 24), DateTime(1901, 5, 6)),
        // Chandra Shumsher born, Wednesday.
        (const NepaliDate(1920, 3, 26), DateTime(1863, 7, 8)),
        // Dev Shumsher deposed.
        (const NepaliDate(1958, 3, 14), DateTime(1901, 6, 27)),
        // Prithvi Bir Bikram Shah died.
        (const NepaliDate(1968, 8, 26), DateTime(1911, 12, 11)),
      ];
      for (final (bs, ad) in events) {
        final a = bs.toDateTime();
        expect([a.year, a.month, a.day], [ad.year, ad.month, ad.day]);
        final b = NepaliDate.fromDateTime(ad);
        expect([b.year, b.month, b.day], [bs.year, bs.month, bs.day]);
      }
    });

    test('new year dates at the start of each data source', () {
      final first = const NepaliDate(1898, 1, 1).toDateTime();
      expect([first.year, first.month, first.day], [1841, 4, 11]);
      final package = const NepaliDate(1901, 1, 1).toDateTime();
      expect([package.year, package.month, package.day], [1844, 4, 11]);
    });

    test('pre-1969 dates round-trip (internally consistent)', () {
      for (var y = 1898; y <= 1968; y++) {
        for (var m = 1; m <= 12; m++) {
          final dim = BsCalendarData.daysInMonth(y, m);
          for (var d = 1; d <= dim; d++) {
            final back =
                NepaliDate.fromDateTime(NepaliDate(y, m, d).toDateTime());
            expect([back.year, back.month, back.day], [y, m, d]);
          }
        }
      }
    });
  });
}
