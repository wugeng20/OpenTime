import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/calendar_data.dart';
import '../core/formatting.dart';
import 'style.dart';
import 'widgets.dart';

/// A month calendar with lunar dates, solar terms, official rest/work days,
/// day details (Ganzhi + Yi/Ji) and a glance at the month's agenda.
///
/// Everything on the page is date-only (UTC midnight) so a DST change never
/// shifts a date cell. The visible "today" highlight still follows the
/// controller's calibrated, user-selected clock.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  static const double _monthChipExtent = 66;

  late final DateTime _anchorToday;
  late final ScrollController _monthScroll;
  late int _viewYear;
  late int _viewMonth;
  late DateTime _selectedDate;
  late CalendarMonthData _data;

  @override
  void initState() {
    super.initState();
    final DateTime now = widget.controller.nowLocal;
    _anchorToday = DateTime.utc(now.year, now.month, now.day);
    _viewYear = _anchorToday.year;
    _viewMonth = _anchorToday.month;
    _selectedDate = _anchorToday;
    _data = calendarMonthFor(_viewYear, _viewMonth);
    _monthScroll = ScrollController(
      // Keep the current month at the leading edge so chips are never cut
      // off on the left side of the ribbon.
      initialScrollOffset: 9 * _monthChipExtent,
    );
  }

  @override
  void dispose() {
    _monthScroll.dispose();
    super.dispose();
  }

  DateTime get _liveToday {
    final DateTime now = widget.controller.nowLocal;
    return DateTime.utc(now.year, now.month, now.day);
  }

  DateTime get _rangeStart =>
      DateTime.utc(_anchorToday.year, _anchorToday.month - 9, 1);

  int _monthIndex(int year, int month) =>
      (year - _rangeStart.year) * 12 + (month - _rangeStart.month);

  void _centerMonthChip() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_monthScroll.hasClients) return;
      final int index = _monthIndex(_viewYear, _viewMonth);
      final double target = (index * _monthChipExtent)
          .clamp(0.0, _monthScroll.position.maxScrollExtent)
          .toDouble();
      _monthScroll.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _setMonth(int year, int month, {int? preferredDay}) {
    final DateTime normalized = DateTime.utc(year, month, 1);
    final CalendarMonthData next = calendarMonthFor(
      normalized.year,
      normalized.month,
    );
    final int day = (preferredDay ?? _selectedDate.day).clamp(
      1,
      next.daysInMonth,
    );
    setState(() {
      _viewYear = normalized.year;
      _viewMonth = normalized.month;
      _data = next;
      _selectedDate = DateTime.utc(normalized.year, normalized.month, day);
    });
    _centerMonthChip();
  }

  void _stepMonth(int delta) {
    final DateTime target = DateTime.utc(_viewYear, _viewMonth + delta, 1);
    final int targetIndex = _monthIndex(target.year, target.month);
    if (targetIndex < 0 || targetIndex >= 25) return;
    _setMonth(target.year, target.month);
  }

  void _goToday() {
    final DateTime today = _liveToday;
    _setMonth(today.year, today.month, preferredDay: today.day);
  }

  void _selectDay(CalendarDayData day) {
    final bool nextMonth =
        day.date.year != _viewYear || day.date.month != _viewMonth;
    setState(() {
      _selectedDate = day.date;
      if (nextMonth) {
        _viewYear = day.date.year;
        _viewMonth = day.date.month;
        _data = calendarMonthFor(_viewYear, _viewMonth);
      }
    });
    if (nextMonth) _centerMonthChip();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < OT.compactBreakpoint;
        final DateTime today = _liveToday;
        final CalendarDayData selected =
            _data.dayFor(_selectedDate) ?? calendarDayFor(_selectedDate);
        final Widget calendar = _CalendarPlate(
          data: _data,
          selectedDate: _selectedDate,
          today: today,
          compact: compact,
          onSelectDay: _selectDay,
        );
        final Widget selectedPanel = _SelectedDayPanel(
          day: selected,
          compact: compact,
        );
        final Widget monthStory = _MonthStory(data: _data, compact: compact);
        final Widget header = _CalendarHeader(
          compact: compact,
          canGoPrevious: _monthIndex(_viewYear, _viewMonth) > 0,
          canGoNext: _monthIndex(_viewYear, _viewMonth) < 24,
          onPrevious: () => _stepMonth(-1),
          onNext: () => _stepMonth(1),
          onToday: _goToday,
        );
        final Widget ribbon = _MonthRibbon(
          controller: _monthScroll,
          start: _rangeStart,
          selectedYear: _viewYear,
          selectedMonth: _viewMonth,
          today: today,
          onSelect: (int year, int month) => _setMonth(year, month),
        );

        final Widget content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            SizedBox(height: compact ? 12 : 16),
            ribbon,
            SizedBox(height: compact ? 12 : 16),
            if (compact) ...<Widget>[
              calendar,
              const SizedBox(height: 12),
              selectedPanel,
              const SizedBox(height: 12),
              monthStory,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(flex: 61, child: calendar),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 39,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        monthStory,
                        const SizedBox(height: 14),
                        selectedPanel,
                      ],
                    ),
                  ),
                ],
              ),
          ],
        );

        return SingleChildScrollView(
          key: const PageStorageKey<String>('calendar-scroll'),
          padding: EdgeInsets.fromLTRB(
            compact ? 16 : 36,
            compact ? 12 : 24,
            compact ? 16 : 36,
            OT.navClearance(context, wide: !compact),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: OT.contentMax),
              child: content,
            ),
          ),
        );
      },
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.compact,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final bool compact;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '日历',
                style: OT.text(
                  size: compact ? 28 : 32,
                  weight: FontWeight.w600,
                  height: 1.1,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '农历 · 节气 · 节假日与宜忌',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OT.text(
                  size: compact ? 12 : 13,
                  color: context.ot.muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _TodayPill(compact: compact, onTap: onToday),
        const SizedBox(width: 8),
        OTRoundIconButton(
          key: const ValueKey<String>('calendar-prev'),
          icon: Icons.chevron_left_rounded,
          tooltip: '上个月',
          onTap: canGoPrevious ? onPrevious : null,
          size: compact ? 34 : 36,
          iconSize: 21,
        ),
        const SizedBox(width: 6),
        OTRoundIconButton(
          key: const ValueKey<String>('calendar-next'),
          icon: Icons.chevron_right_rounded,
          tooltip: '下个月',
          onTap: canGoNext ? onNext : null,
          size: compact ? 34 : 36,
          iconSize: 21,
        ),
      ],
    );
  }
}

class _TodayPill extends StatelessWidget {
  const _TodayPill({required this.compact, required this.onTap});

  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    return Semantics(
      button: true,
      label: '回到今天',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: const ValueKey<String>('calendar-today'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: compact ? 34 : 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ot.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ot.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.today_rounded,
                  size: compact ? 14 : 15,
                  color: ot.ink,
                ),
                const SizedBox(width: 5),
                Text(
                  '今天',
                  style: OT.text(
                    size: compact ? 12 : 12.5,
                    weight: FontWeight.w600,
                    color: ot.ink,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthRibbon extends StatelessWidget {
  const _MonthRibbon({
    required this.controller,
    required this.start,
    required this.selectedYear,
    required this.selectedMonth,
    required this.today,
    required this.onSelect,
  });

  final ScrollController controller;
  final DateTime start;
  final int selectedYear;
  final int selectedMonth;
  final DateTime today;
  final void Function(int year, int month) onSelect;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    return SizedBox(
      height: 44,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (Rect bounds) => const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              Color(0xFFFFFFFF),
              Color(0xFFFFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: <double>[0.0, 0.92, 1.0],
          ).createShader(bounds),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              // Let the final month reach the leading edge too. Without this
              // trailing room a narrow desktop ribbon cannot align chips.
              return SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(
                  right: math.max(0, constraints.maxWidth - 66),
                ),
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < 25; i++)
                      Builder(
                        builder: (BuildContext context) {
                          final DateTime month = DateTime.utc(
                            start.year,
                            start.month + i,
                            1,
                          );
                          final bool selected =
                              month.year == selectedYear &&
                              month.month == selectedMonth;
                          final bool isCurrent =
                              month.year == today.year &&
                              month.month == today.month;
                          final Color foreground = selected
                              ? ot.onInverse
                              : (isCurrent ? ot.ink : ot.muted);
                          return Padding(
                            padding: const EdgeInsets.only(
                              right: 8,
                              top: 2,
                              bottom: 2,
                            ),
                            child: Semantics(
                              button: true,
                              selected: selected,
                              label: '${month.year}年${month.month}月',
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  key: ValueKey<String>(
                                    'calendar-month-${month.year}-${month.month}',
                                  ),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      onSelect(month.year, month.month),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOut,
                                    width: 58,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected ? ot.inverse : ot.paper,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? ot.inverse
                                            : ot.lineSoft,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: <Widget>[
                                        Text(
                                          '${month.year}',
                                          style: OT.text(
                                            size: 8.5,
                                            weight: FontWeight.w500,
                                            color: foreground.withValues(
                                              alpha: selected ? 0.68 : 0.72,
                                            ),
                                            numeric: true,
                                            height: 1.05,
                                          ),
                                        ),
                                        Text(
                                          '${month.month}月',
                                          style: OT.text(
                                            size: 12.5,
                                            weight: FontWeight.w600,
                                            color: foreground,
                                            numeric: true,
                                            height: 1.12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CalendarPlate extends StatelessWidget {
  const _CalendarPlate({
    required this.data,
    required this.selectedDate,
    required this.today,
    required this.compact,
    required this.onSelectDay,
  });

  final CalendarMonthData data;
  final DateTime selectedDate;
  final DateTime today;
  final bool compact;
  final ValueChanged<CalendarDayData> onSelectDay;

  static const List<String> _weekdays = <String>[
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '日',
  ];

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final double cellHeight = compact ? 54 : 68;
    return OTPlate(
      radius: 22,
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 18,
        compact ? 14 : 18,
        compact ? 10 : 18,
        compact ? 10 : 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${data.year}年${data.month}月',
                style: OT.text(
                  size: compact ? 19 : 22,
                  weight: FontWeight.w600,
                  numeric: true,
                  height: 1.1,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${data.lunarMonthLabel} · ${data.lunarYearLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: OT.text(
                    size: compact ? 11 : 12,
                    weight: FontWeight.w500,
                    color: ot.muted,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),
          Row(
            children: <Widget>[
              for (final String label in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: OT.text(
                        size: compact ? 10.5 : 11.5,
                        weight: FontWeight.w600,
                        color: label == '六' || label == '日'
                            ? ot.muted
                            : ot.faint,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          for (int week = 0; week < 6; week++)
            SizedBox(
              height: cellHeight,
              child: Row(
                children: <Widget>[
                  for (int weekday = 0; weekday < 7; weekday++)
                    Expanded(
                      child: _CalendarDayCell(
                        day: data.cells[week * 7 + weekday],
                        selected:
                            data.cells[week * 7 + weekday].date == selectedDate,
                        today: data.cells[week * 7 + weekday].date == today,
                        compact: compact,
                        onTap: () =>
                            onSelectDay(data.cells[week * 7 + weekday]),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.selected,
    required this.today,
    required this.compact,
    required this.onTap,
  });

  final CalendarDayData day;
  final bool selected;
  final bool today;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final Color foreground = selected
        ? ot.onInverse
        : (day.inMonth ? ot.ink : ot.faint.withValues(alpha: 0.42));
    final Color secondary = selected
        ? ot.onInverse.withValues(alpha: 0.64)
        : (day.inMonth ? ot.muted : ot.faint.withValues(alpha: 0.42));
    final String? badge = day.inMonth ? day.scheduleBadge : null;
    final String semanticDate =
        '${day.date.month}月${day.date.day}日${day.inMonth ? '' : '，非本月'}';
    final String festivals = day.festivals.isEmpty
        ? ''
        : '，${day.festivals.join('、')}';
    final String term = day.solarTerm == null ? '' : '，节气${day.solarTerm}';

    return Semantics(
      button: true,
      selected: selected,
      label: '$semanticDate，农历${day.lunarDateLabel}$term$festivals',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: ValueKey<String>(
            'calendar-day-${day.date.year}-${day.date.month}-${day.date.day}',
          ),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(1.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              padding: EdgeInsets.fromLTRB(
                compact ? 3 : 6,
                compact ? 4 : 6,
                compact ? 3 : 6,
                compact ? 3 : 5,
              ),
              decoration: BoxDecoration(
                color: selected ? ot.inverse : Colors.transparent,
                borderRadius: BorderRadius.circular(compact ? 11 : 13),
                border: today && !selected
                    ? Border.all(
                        color: ot.ink.withValues(alpha: 0.78),
                        width: 1.2,
                      )
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${day.date.day}',
                          style: OT.text(
                            size: compact ? 15 : 17,
                            weight: today ? FontWeight.w700 : FontWeight.w600,
                            color: foreground,
                            numeric: true,
                            height: 1.05,
                          ),
                        ),
                      ),
                      if (badge != null)
                        _ScheduleDot(label: badge, isRest: day.isRestDay),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    day.cellLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OT.text(
                      size: compact ? 9 : 10.5,
                      weight: day.solarTerm != null || day.festivals.isNotEmpty
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: secondary,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleDot extends StatelessWidget {
  const _ScheduleDot({required this.label, required this.isRest});

  final String label;
  final bool isRest;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 15,
      height: 15,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isRest ? context.ot.danger : context.ot.info,
        shape: BoxShape.circle,
      ),
      child: Text(
        label,
        style: OT.text(
          size: 8,
          weight: FontWeight.w700,
          color: Colors.white,
          height: 1,
        ),
      ),
    );
  }
}

class _SelectedDayPanel extends StatelessWidget {
  const _SelectedDayPanel({required this.day, required this.compact});

  final CalendarDayData day;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final Color on = ot.onInverse;
    final String? badge = day.scheduleBadge;
    final List<Widget> tags = <Widget>[
      if (day.solarTerm != null) _DarkTag(label: '节气 · ${day.solarTerm}'),
      for (final String festival in day.festivals)
        _DarkTag(label: festival, strong: true),
    ];
    return OTPlate(
      color: ot.inverse,
      borderColor: ot.inverse,
      radius: 22,
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 20,
        compact ? 16 : 19,
        compact ? 16 : 20,
        compact ? 15 : 17,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          '${day.date.month}月${day.date.day}日',
                          style: OT.text(
                            size: compact ? 27 : 30,
                            weight: FontWeight.w600,
                            color: on,
                            numeric: true,
                            height: 1.05,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          weekdayZh(day.date),
                          style: OT.text(
                            size: compact ? 12.5 : 13.5,
                            weight: FontWeight.w500,
                            color: on.withValues(alpha: 0.64),
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '农历${day.lunarDateLabel}',
                      style: OT.text(
                        size: compact ? 12.5 : 13.5,
                        weight: FontWeight.w500,
                        color: on.withValues(alpha: 0.76),
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: day.isRestDay ? ot.danger : ot.info,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        badge,
                        style: OT.text(
                          size: 12,
                          weight: FontWeight.w700,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ),
                    if (day.holidayName != null) ...<Widget>[
                      const SizedBox(height: 5),
                      Text(
                        day.holidayName!,
                        style: OT.text(
                          size: 10.5,
                          weight: FontWeight.w500,
                          color: on.withValues(alpha: 0.62),
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
          if (tags.isNotEmpty) ...<Widget>[
            const SizedBox(height: 11),
            Wrap(spacing: 6, runSpacing: 6, children: tags),
          ],
          const SizedBox(height: 12),
          Container(height: 1, color: on.withValues(alpha: 0.14)),
          const SizedBox(height: 11),
          Text(
            '${day.yearGanZhi}${day.zodiac}年 · ${day.monthGanZhi}月 · ${day.dayGanZhi}日',
            style: OT.text(
              size: compact ? 11.5 : 12.5,
              weight: FontWeight.w500,
              color: on.withValues(alpha: 0.72),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 11),
          _YiJiRow(
            label: '宜',
            values: day.yi.take(8).join(' · '),
            foreground: on,
            compact: compact,
          ),
          const SizedBox(height: 7),
          _YiJiRow(
            label: '忌',
            values: day.ji.take(8).join(' · '),
            foreground: on,
            compact: compact,
          ),
        ],
      ),
    );
  }
}

class _DarkTag extends StatelessWidget {
  const _DarkTag({required this.label, this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final Color on = context.ot.onInverse;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: strong ? on : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        border: strong ? null : Border.all(color: on.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: OT.text(
          size: 10.5,
          weight: FontWeight.w600,
          color: strong ? context.ot.inverse : on.withValues(alpha: 0.9),
          height: 1.1,
        ),
      ),
    );
  }
}

class _YiJiRow extends StatelessWidget {
  const _YiJiRow({
    required this.label,
    required this.values,
    required this.foreground,
    required this.compact,
  });

  final String label;
  final String values;
  final Color foreground;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String safeValues = values.trim().isEmpty ? '—' : values;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: compact ? 22 : 24,
          height: compact ? 20 : 21,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: foreground.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: OT.text(
              size: compact ? 10.5 : 11.5,
              weight: FontWeight.w700,
              color: foreground,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              safeValues,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: OT.text(
                size: compact ? 11.5 : 12.5,
                color: foreground.withValues(alpha: 0.9),
                height: 1.35,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthStory extends StatelessWidget {
  const _MonthStory({required this.data, required this.compact});

  final CalendarMonthData data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final List<Widget> blocks = <Widget>[];
    if (data.solarTermDays.isNotEmpty) {
      blocks.add(
        _StoryBlock(
          title: '节气',
          children: <Widget>[
            for (final CalendarDayData day in data.solarTermDays)
              _AgendaPill(
                leading: '${day.date.day}日',
                label: day.solarTerm ?? '节气',
                filled: false,
              ),
          ],
        ),
      );
    }
    if (data.festivalDays.isNotEmpty) {
      blocks.add(
        _StoryBlock(
          title: '节日',
          children: <Widget>[
            for (final CalendarDayData day in data.festivalDays)
              for (final String festival in day.festivals)
                _AgendaPill(
                  leading: '${day.date.month}/${day.date.day}',
                  label: festival,
                  filled: false,
                ),
          ],
        ),
      );
    }
    if (data.holidayRanges.isNotEmpty) {
      blocks.add(
        _StoryBlock(
          title: '休假与调休',
          children: <Widget>[
            for (final CalendarHolidayRange range in data.holidayRanges)
              _AgendaPill(
                leading: range.daysLabel,
                label: '${range.name} · ${range.isRest ? '休' : '班'}',
                filled: range.isRest,
                isRest: range.isRest,
              ),
          ],
        ),
      );
    }
    if (blocks.isEmpty) {
      blocks.add(
        Text('这个月没有额外的节气或节日标记。', style: OT.text(size: 12, color: ot.muted)),
      );
    }

    return OTPlate(
      radius: 22,
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 18,
        compact ? 15 : 17,
        compact ? 16 : 18,
        compact ? 10 : 13,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '本月一览',
                style: OT.text(
                  size: compact ? 14 : 15,
                  weight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const Spacer(),
              Text(
                '${data.month}月 · ${data.lunarMonthLabel}',
                style: OT.text(
                  size: 11,
                  weight: FontWeight.w500,
                  color: ot.muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
          for (int i = 0; i < blocks.length; i++) ...<Widget>[
            SizedBox(height: i == 0 ? 12 : 10),
            blocks[i],
          ],
        ],
      ),
    );
  }
}

class _StoryBlock extends StatelessWidget {
  const _StoryBlock({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          title,
          style: OT.text(
            size: 10.5,
            weight: FontWeight.w600,
            color: ot.faint,
            letterSpacing: 0.3,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: children),
      ],
    );
  }
}

class _AgendaPill extends StatelessWidget {
  const _AgendaPill({
    required this.leading,
    required this.label,
    required this.filled,
    this.isRest,
  });

  final String leading;
  final String label;
  final bool filled;
  final bool? isRest;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final Color badgeColor = isRest == null
        ? Colors.transparent
        : (isRest! ? ot.danger : ot.info);
    final Color foreground = filled ? Colors.white : ot.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? badgeColor : ot.chip,
        borderRadius: BorderRadius.circular(10),
        border: filled ? null : Border.all(color: ot.lineSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            leading,
            style: OT.text(
              size: 10.5,
              weight: FontWeight.w600,
              color: filled ? Colors.white : ot.muted,
              numeric: true,
              height: 1.1,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: OT.text(
              size: 11.5,
              weight: FontWeight.w500,
              color: foreground,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
