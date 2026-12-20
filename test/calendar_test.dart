import 'package:flutter_test/flutter_test.dart';
import 'package:opentime/core/calendar_data.dart';

void main() {
  group('calendar data', () {
    test('December 2026 is a Monday-first six-week grid', () {
      final CalendarMonthData month = calendarMonthFor(2026, 12);

      expect(month.year, 2026);
      expect(month.month, 12);
      expect(month.daysInMonth, 31);
      expect(month.cells, hasLength(42));
      expect(month.monthDays, hasLength(31));
      expect(month.lunarMonthLabel, '冬月');
      expect(month.lunarYearLabel, '丙午马年');

      expect(month.cells.first.date, DateTime.utc(2026, 11, 30));
      expect(month.cells.first.inMonth, isFalse);
      expect(month.cells.last.date, DateTime.utc(2027, 1, 10));
      expect(month.cells.last.inMonth, isFalse);

      for (int i = 0; i < month.cells.length; i++) {
        final CalendarDayData cell = month.cells[i];
        expect(cell.date.weekday, (i % 7) + 1);
        expect(cell.date.hour, 0);
        expect(cell.date.isUtc, isTrue);
        if (i > 0) {
          expect(cell.date.difference(month.cells[i - 1].date).inDays, 1);
        }
      }
      expect(month.dayFor(DateTime.utc(2026, 12, 1))!.inMonth, isTrue);
      expect(month.dayFor(DateTime.utc(2027, 1, 10))!.inMonth, isFalse);
      expect(month.dayFor(DateTime.utc(2026, 11, 30))!.inMonth, isFalse);
    });

    test('2026-12-19 carries the lunar date, pillars and almanac', () {
      final CalendarDayData day = calendarMonthFor(
        2026,
        12,
      ).dayFor(DateTime.utc(2026, 12, 19))!;

      expect(day.lunarDateLabel, '冬月十一');
      expect(day.lunarMonthLabel, '冬月');
      expect(day.lunarDay, '十一');
      expect(day.cellLabel, '十一');
      expect(day.solarTerm, isNull);
      expect(day.scheduleBadge, isNull);
      expect(day.isRestDay, isFalse);
      expect(day.isMakeupWorkday, isFalse);
      expect(day.yearGanZhi, '丙午');
      expect(day.zodiac, '马');
      expect(day.monthGanZhi, '庚子');
      expect(day.dayGanZhi, '丁卯');
      expect(day.yi, contains('祭祀'));
      expect(day.ji, contains('嫁娶'));
      expect(day.yi, isNotEmpty);
      expect(day.ji, isNotEmpty);
      expect(day.isWeekend, isTrue);
    });

    test('December 2026 exposes 大雪 and 冬至', () {
      final CalendarMonthData month = calendarMonthFor(2026, 12);
      final CalendarDayData snow = month.dayFor(DateTime.utc(2026, 12, 7))!;
      final CalendarDayData solstice = month.dayFor(
        DateTime.utc(2026, 12, 22),
      )!;

      expect(snow.solarTerm, '大雪');
      expect(snow.cellLabel, '大雪');
      expect(solstice.solarTerm, '冬至');
      expect(solstice.cellLabel, '冬至');
      expect(
        month.solarTermDays.map((CalendarDayData day) => day.solarTerm),
        <String>['大雪', '冬至'],
      );
    });

    test(
      'January 2027 knows New Year rest days and Spring Festival makeup',
      () {
        final CalendarMonthData month = calendarMonthFor(2027, 1);
        expect(month.lunarYearLabel, '丙午马年');
        expect(month.lunarMonthLabel, '腊月');

        final CalendarDayData newYear = month.dayFor(DateTime.utc(2027, 1, 1))!;
        expect(newYear.cellLabel, '元旦节');
        expect(newYear.holidayName, '元旦节');
        expect(newYear.isRestDay, isTrue);
        expect(newYear.isMakeupWorkday, isFalse);
        expect(newYear.scheduleBadge, '休');
        expect(newYear.festivals, contains('元旦节'));

        final CalendarDayData makeup = month.dayFor(DateTime.utc(2027, 1, 31))!;
        expect(makeup.cellLabel, '春节');
        expect(makeup.holidayName, '春节');
        expect(makeup.isRestDay, isFalse);
        expect(makeup.isMakeupWorkday, isTrue);
        expect(makeup.scheduleBadge, '班');

        expect(
          month.holidayRanges
              .map(
                (CalendarHolidayRange range) =>
                    '${range.name}|${range.isRest}|${range.daysLabel}',
              )
              .toList(),
          <String>['元旦节|true|1–3日', '春节|false|31日'],
        );
        expect(
          month.solarTermDays.map((CalendarDayData d) => d.solarTerm),
          <String>['小寒', '大寒'],
        );
        expect(month.dayFor(DateTime.utc(2027, 1, 15))!.cellLabel, '腊八节');
      },
    );

    test('February 2027 separates Spring Festival rest and makeup days', () {
      final CalendarMonthData month = calendarMonthFor(2027, 2);
      expect(month.lunarYearLabel, '丁未羊年');
      expect(month.lunarMonthLabel, '正月');

      final CalendarDayData eve = month.dayFor(DateTime.utc(2027, 2, 5))!;
      expect(eve.cellLabel, '除夕');
      expect(eve.festivals, containsAll(<String>['除夕', '春节']));
      expect(eve.isRestDay, isTrue);
      expect(eve.scheduleBadge, '休');

      final CalendarDayData valentines = month.dayFor(
        DateTime.utc(2027, 2, 14),
      )!;
      expect(valentines.holidayName, '春节');
      expect(valentines.isRestDay, isFalse);
      expect(valentines.isMakeupWorkday, isTrue);
      expect(valentines.scheduleBadge, '班');
      expect(valentines.festivals, contains('情人节'));

      expect(
        month.holidayRanges
            .map(
              (CalendarHolidayRange range) =>
                  '${range.name}|${range.isRest}|${range.startDay}-${range.endDay}',
            )
            .toList(),
        <String>['春节|true|5-13', '春节|false|14-14'],
      );
      expect(month.dayFor(DateTime.utc(2027, 2, 4))!.solarTerm, '立春');
      expect(month.dayFor(DateTime.utc(2027, 2, 19))!.solarTerm, '雨水');
      expect(month.dayFor(DateTime.utc(2027, 2, 20))!.cellLabel, '元宵节');
    });

    test('month normalization, lookup and convenience helpers are stable', () {
      final CalendarMonthData january = calendarMonthFor(2027, 1);
      final CalendarMonthData sameJanuary = calendarMonthFor(2026, 13);
      expect(sameJanuary.year, 2027);
      expect(sameJanuary.month, 1);
      expect(sameJanuary.daysInMonth, january.daysInMonth);
      expect(sameJanuary.cells.first.date, january.cells.first.date);
      expect(sameJanuary.dayFor(DateTime.utc(2027, 1, 31))!.holidayName, '春节');

      final CalendarDayData standalone = calendarDayFor(DateTime(2026, 12, 19));
      expect(standalone.date, DateTime.utc(2026, 12, 19));
      expect(standalone.inMonth, isTrue);
      expect(standalone.primaryFestival, isNull);
      expect(standalone.yi, isNotEmpty);
      expect(
        calendarMonthFor(2026, 12).dayFor(DateTime.utc(2026, 9, 1)),
        isNull,
      );
    });
  });
}
