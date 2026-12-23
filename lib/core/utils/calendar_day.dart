/// The calendar day of [time], free of the hour. Kept in UTC so that days
/// can be added and counted without daylight saving getting in the way.
DateTime calendarDay(DateTime time) =>
    DateTime.utc(time.year, time.month, time.day);

String encodeDay(DateTime day) => day.toIso8601String().substring(0, 10);

DateTime decodeDay(String value) => calendarDay(DateTime.parse(value));
