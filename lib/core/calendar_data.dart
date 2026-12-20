import 'package:lunar/lunar.dart';

/// One date in the month grid, enriched with the traditional calendar data
/// used by the calendar page. Calendar dates are date-only UTC values so DST
/// transitions can never shift a date into the previous or next day.
class CalendarDayData {
  const CalendarDayData({
    required this.date,
    required this.inMonth,
    required this.lunarMonthLabel,
    required this.lunarDay,
    required this.lunarDateLabel,
    required this.solarTerm,
    required this.festivals,
    required this.holidayName,
    required this.isRestDay,
    required this.isMakeupWorkday,
    required this.yearGanZhi,
    required this.zodiac,
    required this.monthGanZhi,
    required this.dayGanZhi,
    required this.yi,
    required this.ji,
  });

  final DateTime date;
  final bool inMonth;
  final String lunarMonthLabel;
  final String lunarDay;
  final String lunarDateLabel;
  final String? solarTerm;
  final List<String> festivals;

  /// Name from the official work/rest schedule when this date has one.
  final String? holidayName;
  final bool isRestDay;
  final bool isMakeupWorkday;
  final String yearGanZhi;
  final String zodiac;
  final String monthGanZhi;
  final String dayGanZhi;
  final List<String> yi;
  final List<String> ji;

  bool get isWeekend => date.weekday >= DateTime.saturday;
  String? get primaryFestival => festivals.isEmpty ? null : festivals.first;

  /// Second line in a month cell. Solar terms and festivals are the most
  /// glanceable labels; otherwise the first day of a lunar month shows the
  /// month name and every other day shows its lunar day.
  String get cellLabel {
    final String term = solarTerm ?? '';
    if (term.isNotEmpty) return term;
    if (festivals.isNotEmpty) return festivals.first;
    if (lunarDay == '初一') return lunarMonthLabel;
    return lunarDay;
  }

  String? get scheduleBadge {
    if (isRestDay) return '休';
    if (isMakeupWorkday) return '班';
    return null;
  }
}

/// A consecutive run of official rest days or adjusted workdays in one month.
class CalendarHolidayRange {
  const CalendarHolidayRange({
    required this.name,
    required this.isRest,
    required this.startDay,
    required this.endDay,
  });

  final String name;
  final bool isRest;
  final int startDay;
  final int endDay;

  String get daysLabel =>
      startDay == endDay ? '$startDay日' : '$startDay–$endDay日';
}

class CalendarMonthData {
  const CalendarMonthData({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.cells,
    required this.lunarYearLabel,
    required this.lunarMonthLabel,
  });

  final int year;
  final int month;
  final int daysInMonth;

  /// Always 42 cells (six weeks), starting on the Monday on or before the 1st.
  final List<CalendarDayData> cells;
  final String lunarYearLabel;
  final String lunarMonthLabel;

  List<CalendarDayData> get monthDays =>
      cells.where((CalendarDayData day) => day.inMonth).toList(growable: false);

  List<CalendarDayData> get solarTermDays => monthDays
      .where((CalendarDayData day) => (day.solarTerm ?? '').isNotEmpty)
      .toList(growable: false);

  List<CalendarDayData> get festivalDays => monthDays
      .where((CalendarDayData day) => day.festivals.isNotEmpty)
      .toList(growable: false);

  CalendarDayData? dayFor(DateTime date) {
    for (final CalendarDayData day in cells) {
      if (day.date.year == date.year &&
          day.date.month == date.month &&
          day.date.day == date.day) {
        return day;
      }
    }
    return null;
  }

  /// Groups adjacent official schedule days that share the same holiday name
  /// and the same rest/work flag. Makes "1–3日休" / "31日班" easy to read.
  List<CalendarHolidayRange> get holidayRanges {
    final List<CalendarHolidayRange> ranges = <CalendarHolidayRange>[];
    String? name;
    bool? rest;
    int? start;
    int? end;
    void flush() {
      if (name != null && rest != null && start != null && end != null) {
        ranges.add(
          CalendarHolidayRange(
            name: name!,
            isRest: rest!,
            startDay: start!,
            endDay: end!,
          ),
        );
      }
      name = null;
      rest = null;
      start = null;
      end = null;
    }

    for (final CalendarDayData day in monthDays) {
      final String? dayName = day.holidayName;
      if (dayName == null) {
        flush();
        continue;
      }
      final bool dayRest = day.isRestDay;
      if (name == dayName &&
          rest == dayRest &&
          end != null &&
          day.date.day == end! + 1) {
        end = day.date.day;
      } else {
        flush();
        name = dayName;
        rest = dayRest;
        start = day.date.day;
        end = day.date.day;
      }
    }
    flush();
    return List<CalendarHolidayRange>.unmodifiable(ranges);
  }
}

CalendarDayData _dayData(DateTime date, {required bool inMonth}) {
  final Lunar lunar = Lunar.fromDate(date);
  final Solar solar = Solar.fromYmd(date.year, date.month, date.day);
  final Holiday? holiday = HolidayUtil.getHolidayByYmd(
    date.year,
    date.month,
    date.day,
  );
  final String lunarMonthLabel = '${lunar.getMonthInChinese()}月';
  final String lunarDay = lunar.getDayInChinese();
  final String term = lunar.getJieQi();
  final String? holidayName = holiday?.getName();

  final List<String> festivals = <String>[
    ...lunar.getFestivals(),
    ...solar.getFestivals(),
  ];
  if (holidayName != null && holidayName.isNotEmpty) {
    festivals.add(holidayName);
  }
  final List<String> uniqueFestivals = festivals.toSet().toList(
    growable: false,
  );

  return CalendarDayData(
    date: date,
    inMonth: inMonth,
    lunarMonthLabel: lunarMonthLabel,
    lunarDay: lunarDay,
    lunarDateLabel: '$lunarMonthLabel$lunarDay',
    solarTerm: term.isEmpty ? null : term,
    festivals: List<String>.unmodifiable(uniqueFestivals),
    holidayName: holidayName,
    isRestDay: holiday != null && !holiday.isWork(),
    isMakeupWorkday: holiday != null && holiday.isWork(),
    yearGanZhi: lunar.getYearInGanZhi(),
    zodiac: lunar.getYearShengXiao(),
    monthGanZhi: lunar.getMonthInGanZhi(),
    dayGanZhi: lunar.getDayInGanZhi(),
    yi: List<String>.unmodifiable(lunar.getDayYi()),
    ji: List<String>.unmodifiable(lunar.getDayJi()),
  );
}

/// Data for a single date in its own month. The page uses
/// [calendarMonthFor] for the six-week grid; this helper is convenient for
/// tests and for date-focused summaries.
CalendarDayData calendarDayFor(DateTime day) {
  final DateTime date = DateTime.utc(day.year, day.month, day.day);
  return _dayData(date, inMonth: true);
}

CalendarMonthData calendarMonthFor(int year, int month) {
  final int normalizedYear = year + ((month - 1) ~/ 12);
  final int normalizedMonth = (month - 1) % 12 + 1;
  final DateTime first = DateTime.utc(normalizedYear, normalizedMonth, 1);
  final DateTime nextMonth = DateTime.utc(
    normalizedYear,
    normalizedMonth + 1,
    1,
  );
  final int daysInMonth = nextMonth.difference(first).inDays;
  final int leading = first.weekday - DateTime.monday;
  final DateTime gridStart = first.subtract(Duration(days: leading));

  final List<CalendarDayData> cells = List<CalendarDayData>.generate(42, (
    int index,
  ) {
    final DateTime date = DateTime.utc(
      gridStart.year,
      gridStart.month,
      gridStart.day + index,
    );
    final bool inMonth =
        date.year == normalizedYear && date.month == normalizedMonth;
    return _dayData(date, inMonth: inMonth);
  }, growable: false);

  final DateTime representative = DateTime.utc(
    normalizedYear,
    normalizedMonth,
    15,
  );
  final Lunar lunar = Lunar.fromDate(representative);

  return CalendarMonthData(
    year: normalizedYear,
    month: normalizedMonth,
    daysInMonth: daysInMonth,
    cells: List<CalendarDayData>.unmodifiable(cells),
    lunarYearLabel: '${lunar.getYearInGanZhi()}${lunar.getYearShengXiao()}年',
    lunarMonthLabel: '${lunar.getMonthInChinese()}月',
  );
}
