import 'package:lunar/lunar.dart';

/// Lunar date, Gregorian progress and the next festival for a local calendar
/// day. Dates with no timezone are intentional date-only values.
class CalendarInfo {
  final String lunarMonthDay;
  final String? todayFestivalName;
  final String nextFestivalName;
  final DateTime nextFestivalDate;
  final int daysToNextFestival;
  final int dayOfYear;
  final int daysInYear;
  final int daysToNewYear;

  const CalendarInfo({
    required this.lunarMonthDay,
    required this.todayFestivalName,
    required this.nextFestivalName,
    required this.nextFestivalDate,
    required this.daysToNextFestival,
    required this.dayOfYear,
    required this.daysInYear,
    required this.daysToNewYear,
  });
}

String _lunarLabel(Lunar lunar) =>
    '${lunar.getMonthInChinese()}月${lunar.getDayInChinese()}';

List<String> _festivalsOn(DateTime day) {
  final List<String> names = <String>[];
  final Lunar lunar = Lunar.fromDate(day);
  final int month = lunar.getMonth();
  final int lunarDay = lunar.getDay();

  if (month == 1 && lunarDay == 1) names.add('春节');
  if (month == 1 && lunarDay == 15) names.add('元宵节');
  if (month == 5 && lunarDay == 5) names.add('端午节');
  if (month == 8 && lunarDay == 15) names.add('中秋节');
  if (month == 12 && lunarDay == 8) names.add('腊八节');
  if (lunar.getJieQi() == '清明') names.add('清明节');

  if (day.month == 1 && day.day == 1) names.add('元旦');
  if (day.month == 5 && day.day == 1) names.add('劳动节');
  if (day.month == 10 && day.day == 1) names.add('国庆节');
  return names;
}

CalendarInfo calendarInfoFor(DateTime localDate) {
  final DateTime date = DateTime.utc(
    localDate.year,
    localDate.month,
    localDate.day,
  );
  final Lunar lunar = Lunar.fromDate(date);
  final DateTime startOfYear = DateTime.utc(date.year, 1, 1);
  final DateTime startOfNextYear = DateTime.utc(date.year + 1, 1, 1);
  final int dayOfYear = date.difference(startOfYear).inDays + 1;
  final int daysInYear = startOfNextYear.difference(startOfYear).inDays;

  final List<String> todayNames = _festivalsOn(date);
  DateTime nextDate = date;
  String nextName = '';
  int daysUntil = 0;
  for (int i = 0; i < 400; i++) {
    final DateTime candidate = date.add(Duration(days: i));
    final List<String> names = i == 0 ? todayNames : _festivalsOn(candidate);
    if (names.isNotEmpty) {
      nextDate = candidate;
      nextName = names.first;
      daysUntil = i;
      break;
    }
  }

  return CalendarInfo(
    lunarMonthDay: _lunarLabel(lunar),
    todayFestivalName: todayNames.isEmpty ? null : todayNames.first,
    nextFestivalName: nextName,
    nextFestivalDate: nextDate,
    daysToNextFestival: daysUntil,
    dayOfYear: dayOfYear,
    daysInYear: daysInYear,
    daysToNewYear: startOfNextYear.difference(date).inDays,
  );
}
