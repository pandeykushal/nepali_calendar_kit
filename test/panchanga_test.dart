import 'package:flutter_test/flutter_test.dart';
import 'package:nepali_calendar_kit/src/engine/language.dart';
import 'package:nepali_calendar_kit/src/engine/nepali_date.dart';
import 'package:nepali_calendar_kit/src/engine/nepali_panchanga.dart';

void main() {
  test('tithi matches the official 2083 Rashtriya Panchangam', () {
    // Baisakh 5 to 18, 2083, from https://npns.gov.np/. Tithi 6 is skipped.
    const official = [1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15];
    expect([
      for (var day = 5; day <= 18; day++)
        NepaliPanchanga.of(NepaliDate(2083, 1, day)).tithi.index,
    ], official);
  });

  test('tithi on older dates matches the Nepali Patro converter', () {
    expect(NepaliPanchanga.of(const NepaliDate(1983, 2, 4)).tithi.index, 5);
    expect(NepaliPanchanga.of(const NepaliDate(1990, 10, 2)).tithi.index, 30);
    expect(NepaliPanchanga.of(const NepaliDate(2000)).tithi.index, 9);
  });

  test('sunrise and sunset in Kathmandu', () {
    final p = NepaliPanchanga.of(const NepaliDate(2083, 9, 10));
    int minutes(DateTime t) => t.hour * 60 + t.minute;
    expect([p.sunrise.year, p.sunrise.month, p.sunrise.day], [2026, 12, 25]);
    // Published: 6:52 and 17:16.
    expect(minutes(p.sunrise), inInclusiveRange(6 * 60 + 50, 6 * 60 + 54));
    expect(minutes(p.sunset), inInclusiveRange(17 * 60 + 14, 17 * 60 + 18));
  });

  test('tithi names', () {
    const purnima = NepaliTithi(15);
    const aunsi = NepaliTithi(30);
    const krishnaEkadashi = NepaliTithi(26);
    expect(purnima.name(Language.english), 'Purnima');
    expect(aunsi.name(Language.nepali), 'औंसी');
    expect(krishnaEkadashi.name(Language.english), 'Ekadashi');
    expect(krishnaEkadashi.paksha(Language.english), 'Krishna Paksha');
  });

  test('rejects latitudes where the sun may not rise', () {
    expect(
      () => NepaliPanchanga.of(const NepaliDate(2083), latitude: 80),
      throwsArgumentError,
    );
  });
}
