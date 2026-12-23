import 'dart:math' as math;

import 'calculation_method.dart';

/// Prayer times worked out on the device from the sun's position, so they
/// need no internet. The results match api.aladhan.com, which the app used
/// before, to the minute, except Asr: that API is up to two minutes off
/// because it uses a later day's sun position.
class PrayerCalculator {
  PrayerCalculator._();

  /// The sun's centre is this far below the horizon at sunrise and sunset
  /// (its radius plus atmospheric refraction).
  static const _horizonAngle = 0.833;

  /// Times for [day] in the device's own time zone, keyed by prayer name in
  /// chronological order.
  static Map<String, DateTime> timesFor({
    required DateTime day,
    required double latitude,
    required double longitude,
    required CalculationMethod method,
    bool isRamadan = false,
  }) {
    // Around midsummer and midwinter the sun doesn't rise or set at all close
    // to the poles. Use the nearest latitude where it does, as is commonly
    // ruled for those places.
    var usableLatitude = latitude;
    var sun = _Sun(day, usableLatitude, longitude);
    while (sun.hourAngle(_horizonAngle, 18) == null) {
      usableLatitude -= usableLatitude.sign;
      sun = _Sun(day, usableLatitude, longitude);
    }

    final noon = sun.noon(12);
    final sunrise = sun.before(_horizonAngle, 6)!;
    final sunset = sun.after(_horizonAngle, 18)!;
    final night = 24 - (sunset - sunrise);

    // Far from the equator the sky may never get dark enough for the Fajr or
    // Isha angle. Cap both at a share of the night that grows with the angle.
    double cap(double angle) => angle / 60 * night;
    final fajrCap = sunrise - cap(method.fajrAngle);
    final fajrByAngle = sun.before(method.fajrAngle, 5);
    final fajr =
        fajrByAngle == null || fajrByAngle < fajrCap ? fajrCap : fajrByAngle;

    final maghrib = sunset + method.maghribMinutes / 60;
    final double isha;
    final ishaAngle = method.ishaAngle;
    if (ishaAngle == null) {
      final minutes =
          isRamadan ? method.ishaMinutesInRamadan : method.ishaMinutes;
      isha = maghrib + minutes / 60;
    } else {
      final ishaCap = sunset + cap(ishaAngle);
      final ishaByAngle = sun.after(ishaAngle, 18);
      isha =
          ishaByAngle == null || ishaByAngle > ishaCap ? ishaCap : ishaByAngle;
    }

    final midnightUtc = DateTime.utc(day.year, day.month, day.day);
    DateTime at(double solarHours, [int offset = 0]) {
      final minutes = ((solarHours - longitude / 15) * 60).round() + offset;
      return midnightUtc.add(Duration(minutes: minutes)).toLocal();
    }

    return {
      'Fajr': at(fajr),
      'Sunrise': at(sunrise, method.sunriseOffset),
      'Dhuhr': at(noon, method.dhuhrOffset),
      'Asr': at(sun.asr(15), method.asrOffset),
      'Maghrib': at(maghrib, method.maghribOffset),
      'Isha': at(isha),
    };
  }

  /// Degrees clockwise from true north towards the Kaaba.
  static double qiblaDirection(double latitude, double longitude) {
    const kaabaLatitude = 21.4225241;
    const kaabaLongitude = 39.8261818;
    final delta = _rad(kaabaLongitude - longitude);
    final y = math.sin(delta);
    final x =
        math.cos(_rad(latitude)) * math.tan(_rad(kaabaLatitude)) -
        math.sin(_rad(latitude)) * math.cos(delta);
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }
}

double _rad(double degrees) => degrees * math.pi / 180;
double _deg(double radians) => radians * 180 / math.pi;

/// The sun over one place on one day. Hours are local solar clock hours:
/// UTC plus longitude / 15.
class _Sun {
  _Sun(DateTime day, this.latitude, double longitude)
    : _julianDay =
          DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch /
              Duration.millisecondsPerDay +
          2440587.5 -
          longitude / 360;

  final double latitude;
  final double _julianDay;

  /// Declination (degrees) and equation of time (hours), from the US Naval
  /// Observatory's low-precision formulas.
  (double, double) _position(double hour) {
    final d = _julianDay + hour / 24 - 2451545.0;
    final g = _rad((357.529 + 0.98560028 * d) % 360);
    final q = (280.459 + 0.98564736 * d) % 360;
    final l = _rad((q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g)) % 360);
    final e = _rad(23.439 - 0.00000036 * d);
    final rightAscension =
        _deg(math.atan2(math.cos(e) * math.sin(l), math.cos(l))) / 15;
    var equation = (q / 15 - rightAscension) % 24;
    if (equation > 12) equation -= 24;
    return (_deg(math.asin(math.sin(e) * math.sin(l))), equation);
  }

  double noon(double near) => 12 - _position(near).$2;

  /// Hours between noon and the sun being [angle] degrees below the horizon,
  /// or null if it never gets there.
  double? hourAngle(double angle, double near) {
    final declination = _rad(_position(near).$1);
    final lat = _rad(latitude);
    final cosine =
        (-math.sin(_rad(angle)) - math.sin(declination) * math.sin(lat)) /
        (math.cos(declination) * math.cos(lat));
    if (cosine < -1 || cosine > 1) return null;
    return _deg(math.acos(cosine)) / 15;
  }

  double? before(double angle, double near) {
    final hours = hourAngle(angle, near);
    return hours == null ? null : noon(near) - hours;
  }

  double? after(double angle, double near) {
    final hours = hourAngle(angle, near);
    return hours == null ? null : noon(near) + hours;
  }

  /// When an object's shadow has grown by its own height since noon.
  double asr(double near) {
    final declination = _position(near).$1;
    final shadow = 1 + math.tan(_rad((latitude - declination).abs()));
    final altitude = _deg(math.atan(1 / shadow));
    return after(-altitude, near)!;
  }
}
