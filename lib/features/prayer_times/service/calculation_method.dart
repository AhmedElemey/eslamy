/// Muslim World League: used wherever no more specific authority is listed.
const defaultCalculationMethod = 3;

/// Aladhan calculation method of the authority that publishes prayer times in
/// each time zone. The device's time zone stands in for its country, so no
/// extra geocoding request is needed.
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
