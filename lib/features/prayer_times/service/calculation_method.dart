/// How one authority defines the prayer times. Angles are degrees of the sun
/// below the horizon.
class CalculationMethod {
  const CalculationMethod({
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutes = 90,
    int? ishaMinutesInRamadan,
    this.maghribMinutes = 0,
    this.sunriseOffset = 0,
    this.dhuhrOffset = 0,
    this.asrOffset = 0,
    this.maghribOffset = 0,
  }) : ishaMinutesInRamadan = ishaMinutesInRamadan ?? ishaMinutes;

  final double fajrAngle;

  /// Null when Isha is a fixed time after Maghrib ([ishaMinutes]) instead.
  final double? ishaAngle;
  final int ishaMinutes;
  final int ishaMinutesInRamadan;

  /// Minutes after sunset.
  final int maghribMinutes;

  /// Safety margins in minutes that the authority adds to the exact times.
  final int sunriseOffset;
  final int dhuhrOffset;
  final int asrOffset;
  final int maghribOffset;
}

/// Parameters by the method ids of api.aladhan.com (/v1/methods).
const _methods = {
  1: CalculationMethod(fajrAngle: 18, ishaAngle: 18),
  2: CalculationMethod(fajrAngle: 15, ishaAngle: 15),
  3: CalculationMethod(fajrAngle: 18, ishaAngle: 17),
  4: CalculationMethod(fajrAngle: 18.5, ishaMinutesInRamadan: 120),
  5: CalculationMethod(fajrAngle: 19.5, ishaAngle: 17.5),
  9: CalculationMethod(fajrAngle: 18, ishaAngle: 17.5),
  10: CalculationMethod(fajrAngle: 18),
  11: CalculationMethod(fajrAngle: 20, ishaAngle: 18),
  12: CalculationMethod(fajrAngle: 12, ishaAngle: 12),
  13: CalculationMethod(
    fajrAngle: 18,
    ishaAngle: 17,
    sunriseOffset: -7,
    dhuhrOffset: 5,
    asrOffset: 4,
    maghribOffset: 7,
  ),
  14: CalculationMethod(fajrAngle: 16, ishaAngle: 15),
  16: CalculationMethod(
    fajrAngle: 18.2,
    ishaAngle: 18.2,
    dhuhrOffset: 3,
    maghribOffset: 3,
  ),
  17: CalculationMethod(fajrAngle: 20, ishaAngle: 18),
  18: CalculationMethod(fajrAngle: 18, ishaAngle: 18),
  19: CalculationMethod(fajrAngle: 18, ishaAngle: 17),
  20: CalculationMethod(fajrAngle: 20, ishaAngle: 18),
  21: CalculationMethod(
    fajrAngle: 19,
    ishaAngle: 17,
    dhuhrOffset: 5,
    maghribOffset: 5,
  ),
  23: CalculationMethod(fajrAngle: 18, ishaAngle: 18, maghribMinutes: 5),
};

CalculationMethod calculationMethodById(int id) =>
    _methods[id] ?? _methods[defaultCalculationMethod]!;

/// Muslim World League: used wherever no more specific authority is listed.
const defaultCalculationMethod = 3;

/// Aladhan calculation method of the authority that publishes prayer times in
/// each time zone. The device's time zone stands in for its country, so no
/// geocoding request is needed.
const _methodByTimezone = {
  'Africa/Cairo': 5, // Egyptian General Authority of Survey
  'Asia/Riyadh': 4, // Umm Al-Qura University, Makkah
  'Asia/Kuwait': 9,
  'Asia/Qatar': 10,
  'Asia/Dubai': 16,
  'Asia/Amman': 23,
  'Africa/Casablanca': 21,
  'Africa/Algiers': 19,
  'Africa/Tunis': 18,
  'Europe/Istanbul': 13, // Diyanet
  'Europe/Paris': 12, // Union des organisations islamiques de France
  'Europe/Moscow': 14,
  'Asia/Karachi': 1, // University of Islamic Sciences, Karachi
  'Asia/Kolkata': 1,
  'Asia/Calcutta': 1,
  'Asia/Dhaka': 1,
  'Asia/Kuala_Lumpur': 17, // JAKIM
  'Asia/Singapore': 11,
  'Asia/Jakarta': 20, // Kementerian Agama
  'America/New_York': 2, // Islamic Society of North America
  'America/Detroit': 2,
  'America/Chicago': 2,
  'America/Denver': 2,
  'America/Phoenix': 2,
  'America/Los_Angeles': 2,
  'America/Toronto': 2,
  'America/Winnipeg': 2,
  'America/Edmonton': 2,
  'America/Vancouver': 2,
  'America/Halifax': 2,
};

int calculationMethodFor(String? timezone) =>
    _methodByTimezone[timezone] ?? defaultCalculationMethod;
