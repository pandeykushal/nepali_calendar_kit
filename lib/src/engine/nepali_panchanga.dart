import 'dart:math' as math;

import 'language.dart';
import 'nepali_date.dart';

/// A lunar day (tithi), 1 to 30.
///
/// 1-15 are the bright half (Shukla Paksha, ending on Purnima) and 16-30 the
/// dark half (Krishna Paksha, ending on Aunsi).
class NepaliTithi {
  /// Creates the tithi with the given 1-based [index] (1-30).
  const NepaliTithi(this.index) : assert(index >= 1 && index <= 30);

  /// Position in the lunar month, 1 (Shukla Pratipada) to 30 (Aunsi).
  final int index;

  /// Whether this is in the bright half (Shukla Paksha).
  bool get isShukla => index <= 15;

  /// Day within the half-month, 1-15.
  int get number => isShukla ? index : index - 15;

  /// Name in [language], e.g. `Ekadashi` / `एकादशी`.
  String name(Language language) {
    final np = language == Language.nepali;
    if (index == 30) return np ? 'औंसी' : 'Aunsi';
    return (np ? _namesNp : _namesEn)[number - 1];
  }

  /// Half-month name in [language], e.g. `Shukla Paksha` / `शुक्ल पक्ष`.
  String paksha(Language language) {
    if (language == Language.nepali) {
      return isShukla ? 'शुक्ल पक्ष' : 'कृष्ण पक्ष';
    }
    return isShukla ? 'Shukla Paksha' : 'Krishna Paksha';
  }

  static const List<String> _namesEn = <String>[
    'Pratipada',
    'Dwitiya',
    'Tritiya',
    'Chaturthi',
    'Panchami',
    'Shashthi',
    'Saptami',
    'Ashtami',
    'Navami',
    'Dashami',
    'Ekadashi',
    'Dwadashi',
    'Trayodashi',
    'Chaturdashi',
    'Purnima',
  ];

  static const List<String> _namesNp = <String>[
    'प्रतिपदा',
    'द्वितीया',
    'तृतीया',
    'चतुर्थी',
    'पञ्चमी',
    'षष्ठी',
    'सप्तमी',
    'अष्टमी',
    'नवमी',
    'दशमी',
    'एकादशी',
    'द्वादशी',
    'त्रयोदशी',
    'चतुर्दशी',
    'पूर्णिमा',
  ];

  @override
  bool operator ==(Object other) =>
      other is NepaliTithi && other.index == index;

  @override
  int get hashCode => index.hashCode;

  @override
  String toString() => 'NepaliTithi($index)';
}

/// Sunrise, sunset and the tithi at sunrise for one day, calculated offline.
///
/// The tithi uses the traditional Surya Siddhanta method, like Nepali patros.
/// One that ends close to sunrise can still differ from a printed patro, so use
/// an official panchanga for rituals and festival dates.
class NepaliPanchanga {
  const NepaliPanchanga._(this.sunrise, this.sunset, this.tithi);

  /// Calculates the panchanga for [date]. Defaults to Kathmandu; pass
  /// [latitude] and [longitude] in degrees for another place in Nepal.
  factory NepaliPanchanga.of(
    NepaliDate date, {
    double latitude = 27.7172,
    double longitude = 85.324,
  }) {
    if (!(latitude.abs() <= 60)) {
      throw ArgumentError.value(latitude, 'latitude', 'Must be -60 to 60');
    }
    final ad = date.toDateTime();
    final midnight =
        DateTime.utc(ad.year, ad.month, ad.day).millisecondsSinceEpoch /
                Duration.millisecondsPerDay +
            2440587.5;
    final rise = _sunEvent(midnight, latitude, longitude, rising: true);
    final set = _sunEvent(midnight, latitude, longitude, rising: false);

    // Nepal moved from UTC+5:30 to UTC+5:45 at the start of 1986.
    final offset = ad.year < 1986 ? 330 : 345;
    DateTime clock(double julianDay) => DateTime(
          ad.year,
          ad.month,
          ad.day,
          0,
          ((julianDay - midnight) * 1440 + offset).round(),
        );

    return NepaliPanchanga._(
      clock(rise),
      clock(set),
      NepaliTithi((_traditionalElongation(rise) ~/ 12) % 30 + 1),
    );
  }

  /// Sunrise in Nepal clock time, to the minute.
  final DateTime sunrise;

  /// Sunset in Nepal clock time, to the minute.
  final DateTime sunset;

  /// The tithi in effect at sunrise, which names the day.
  final NepaliTithi tithi;

  static double _sin(double degrees) => math.sin(degrees * math.pi / 180);
  static double _cos(double degrees) => math.cos(degrees * math.pi / 180);

  /// Julian centuries since J2000, with a fixed 70 s clock correction.
  static double _centuries(double julianDay) =>
      (julianDay - 2451545 + 70 / 86400) / 36525;

  /// Apparent solar longitude in degrees (Meeus, ch. 25, low precision).
  static double _sunLongitude(double julianDay) {
    final t = _centuries(julianDay);
    final m = 357.52911 + 35999.05029 * t;
    return (280.46646 +
            36000.76983 * t +
            (1.914602 - 0.004817 * t) * _sin(m) +
            (0.019993 - 0.000101 * t) * _sin(2 * m) +
            0.000289 * _sin(3 * m) -
            0.00569) %
        360;
  }

  /// Degrees the moon is ahead of the sun by the traditional Surya Siddhanta,
  /// which Nepali patros use for the tithi. Modern astronomy gives a different
  /// tithi on roughly one day in twelve.
  static double _traditionalElongation(double julianDay) {
    // Days since the start of Kali Yuga, midnight at Ujjain (75.77 E).
    final days = julianDay + 75.77 / 360 - 588465.5;
    double mean(int revolutions) => days * revolutions / 1577917828 * 360;
    double corrected(double mean, double apogee, double epicycle) {
      final s = _sin(apogee - mean);
      final size = (epicycle - s.abs() / 3) / 360;
      return mean + math.asin(size * s) * 180 / math.pi;
    }

    final sun = corrected(mean(4320000), 77 + 17 / 60, 14);
    // 488199: the text's 488203 with the customary correction (bija) of -4.
    final moon = corrected(mean(57753336), 90 + mean(488199), 32);
    return (moon - sun) % 360;
  }

  /// Julian day of sunrise or sunset on the day starting at [midnight] UTC.
  static double _sunEvent(
    double midnight,
    double latitude,
    double longitude, {
    required bool rising,
  }) {
    final sign = rising ? -1 : 1;
    var time = midnight + 0.5 - longitude / 360 + sign * 0.25;
    for (var i = 0; i < 3; i++) {
      final t = _centuries(time);
      final sun = _sunLongitude(time);
      final tilt = 23.4393 - 0.013 * t;
      final sinDec = _sin(tilt) * _sin(sun);
      final cosDec = math.sqrt(1 - sinDec * sinDec);
      final rightAscension =
          math.atan2(_cos(tilt) * _sin(sun), _cos(sun)) * 180 / math.pi;
      final meanSun = 280.46646 + 36000.76983 * t - 0.0057183;
      final equationOfTime = (meanSun - rightAscension + 180) % 360 - 180;
      // -0.833 degrees: refraction plus the sun's radius.
      final hourAngle = math.acos(
            (_sin(-0.833) - _sin(latitude) * sinDec) /
                (_cos(latitude) * cosDec),
          ) *
          180 /
          math.pi;
      time = midnight +
          0.5 +
          (sign * hourAngle - longitude - equationOfTime) / 360;
    }
    return time;
  }
}
