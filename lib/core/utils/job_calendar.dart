/// JobConnect uses Cambodia calendar days (UTC+7), regardless of device zone.
/// Date pickers and API date-only fields use the year, month and day directly.
class JobCalendar {
  JobCalendar._();

  static const _offset = Duration(hours: 7);

  static DateTime day([DateTime? instant]) {
    final local = (instant ?? DateTime.now()).toUtc().add(_offset);
    return DateTime(local.year, local.month, local.day);
  }

  static Duration untilTomorrow() {
    final now = DateTime.now().toUtc().add(_offset);
    return DateTime.utc(now.year, now.month, now.day + 1).difference(now);
  }

  static String apiDate(DateTime date) =>
      date.toIso8601String().split('T').first;
}
