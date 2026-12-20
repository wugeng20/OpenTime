import 'dart:async';

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/city_display.dart';
import '../core/formatting.dart';
import '../core/models.dart';
import '../core/time_standards.dart';
import 'seconds_dial.dart';
import 'style.dart';
import 'widgets.dart';

/// Opens the full-window, in-app clock detail surface.
///
/// This is an ordinary navigator route: it covers OpenTime's own window and
/// navigation, but it never asks the operating system to enter full screen.
Future<void> showClockDetail(
  BuildContext context,
  AppController controller,
  ClockChoice choice,
) {
  return _openDetail(
    context,
    _ClockDetailPage(controller: controller, choice: choice),
  );
}

/// Opens the full-window detail surface for a city from the world board.
Future<void> showCityDetail(
  BuildContext context,
  AppController controller,
  City city,
) {
  return _openDetail(
    context,
    _CityDetailPage(controller: controller, city: city),
  );
}

/// Opens the full-window detail surface for a fixed-offset standard time.
Future<void> showStandardDetail(
  BuildContext context,
  AppController controller,
  TimeStandard standard,
) {
  return _openDetail(
    context,
    _StandardDetailPage(controller: controller, standard: standard),
  );
}

Future<void> _openDetail(BuildContext context, Widget page) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 190),
      pageBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) => page,
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            final Animation<double> curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.975, end: 1).animate(curved),
                child: child,
              ),
            );
          },
    ),
  );
}

/// Full-window detail shell: brand line, close button and Esc support.
class _DetailScaffold extends StatelessWidget {
  const _DetailScaffold({required this.section, required this.child});

  final String section;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final bool compact =
        MediaQuery.sizeOf(context).width < OT.compactBreakpoint;
    final double edge = compact ? 20 : 40;
    void close() => Navigator.of(context).maybePop();

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): close,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: ot.canvas,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    edge,
                    compact ? 10 : 18,
                    edge,
                    0,
                  ),
                  child: Row(
                    children: <Widget>[
                      Text(
                        'OpenTime',
                        style: OT.text(
                          size: compact ? 19 : 21,
                          weight: FontWeight.w600,
                          letterSpacing: -0.35,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(width: 1, height: 16, color: ot.line),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          section,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OT.text(
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: ot.muted,
                            height: 1.2,
                          ),
                        ),
                      ),
                      OTPillButton(
                        key: const ValueKey<String>('detail-close'),
                        label: '关闭',
                        icon: Icons.close_rounded,
                        onPressed: close,
                        filled: false,
                        dense: true,
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the hero clock and its information card side by side on wide windows
/// and stacks them on phones. The whole surface scrolls when content is tall.
class _DetailViewport extends StatelessWidget {
  const _DetailViewport({required this.hero, required this.side});

  final Widget hero;
  final Widget side;

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.sizeOf(context).width >= 860;
    final double edge = wide ? 40 : 20;
    final Widget content = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: hero),
              const SizedBox(width: 44),
              SizedBox(width: 380, child: side),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[hero, const SizedBox(height: 22), side],
          );
    return SingleChildScrollView(
      key: const ValueKey<String>('detail-scroll'),
      padding: EdgeInsets.fromLTRB(edge, wide ? 32 : 14, edge, wide ? 36 : 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: content,
        ),
      ),
    );
  }
}

/// The large hero readout: stacked HH / mm digits and the live seconds dial.
class _HeroClock extends StatelessWidget {
  const _HeroClock({required this.time, required this.large});

  final DateTime time;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final double size = large ? 170 : 98;
    final double dial = large ? 146 : 84;
    final TextStyle digits = OT.text(
      size: size,
      weight: FontWeight.w500,
      height: 0.86,
      letterSpacing: -size * 0.055,
      numeric: true,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(twoDigits(time.hour), style: digits),
              Text(twoDigits(time.minute), style: digits),
            ],
          ),
          SizedBox(width: large ? 28 : 16),
          KeyedSubtree(
            key: const ValueKey<String>('detail-seconds'),
            child: SecondsDial(
              second: time.second,
              foreground: ot.ink,
              dim: ot.ink.withValues(alpha: 0.22),
              diameter: dial,
              fontSize: large ? 50 : 30,
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact status chip used for daylight, work window and relative day.
class _DetailTag extends StatelessWidget {
  const _DetailTag({
    required this.label,
    this.icon,
    this.color,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final Color foreground = filled ? ot.onInverse : (color ?? ot.muted);
    final Color background = filled
        ? ot.ink
        : color == null
        ? ot.chip
        : color!.withValues(alpha: 0.13);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: OT.text(
              size: 11.8,
              weight: FontWeight.w600,
              color: foreground,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfo {
  const _DetailInfo(this.label, this.value);

  final String label;
  final String value;
}

/// Bordered information card used on the right of the split detail layout.
class _DetailInfoCard extends StatelessWidget {
  const _DetailInfoCard({required this.title, required this.rows});

  final String title;
  final List<_DetailInfo> rows;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: ot.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ot.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title,
            style: OT.text(
              size: 12.5,
              weight: FontWeight.w600,
              color: ot.muted,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) Container(height: 1, color: ot.lineSoft),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 78,
                    child: Text(
                      rows[i].label,
                      style: OT.text(
                        size: 11.5,
                        weight: FontWeight.w500,
                        color: ot.muted,
                        height: 1.38,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      style: OT.text(
                        size: 13.4,
                        weight: FontWeight.w500,
                        height: 1.36,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrimaryClockBanner extends StatelessWidget {
  const _PrimaryClockBanner();

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ot.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ot.line),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.check_circle_rounded, size: 20, color: ot.success),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '当前主时钟',
              style: OT.text(size: 13.4, weight: FontWeight.w600, height: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockDetailPage extends StatelessWidget {
  const _ClockDetailPage({required this.controller, required this.choice});

  final AppController controller;
  final ClockChoice choice;

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      section: '时钟详情',
      child: _DetailClockBuilder(
        controller: controller,
        builder: (BuildContext context) {
          final OTPalette ot = context.ot;
          final bool wide = MediaQuery.sizeOf(context).width >= 860;
          final bool utcChoice = choice == ClockChoice.utc;
          final DateTime time = utcChoice
              ? controller.nowUtc
              : controller.nowLocal;
          final Duration localOffset = controller.localUtcOffset;
          final Duration standardOffset = utcChoice
              ? Duration.zero
              : controller.cityStandardOffset(controller.localCity);
          final TimeStandard? standard = standardForOffsetMinutes(
            standardOffset.inMinutes,
          );
          final String standardLine =
              standard?.label ??
              (utcChoice
                  ? 'UTC · UTC+0 协调世界时'
                  : '${formatUtcOffset(standardOffset)} 标准时间');
          final bool active = controller.isUtcPrimary == utcChoice;

          final String dstLine;
          if (utcChoice) {
            dstLine = '不实行夏令时 · 固定 UTC+0';
          } else if (controller.cityUsesDst(controller.localCity)) {
            dstLine = controller.cityIsDst(controller.localCity)
                ? '当前实行夏令时 · 标准偏移 ${formatUtcOffset(standardOffset)}'
                : '当前为冬令时 · 标准偏移 ${formatUtcOffset(standardOffset)}';
          } else {
            dstLine = '全年固定偏移 ${formatUtcOffset(standardOffset)} · 不实行夏令时';
          }

          final Widget hero = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      utcChoice ? 'UTC+0' : '本地时间',
                      style: OT.text(
                        size: wide ? 40 : 29,
                        weight: FontWeight.w600,
                        height: 1.08,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  if (active)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ot.ink,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: ot.onInverse,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '主时钟',
                            style: OT.text(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: ot.onInverse,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                standardLine,
                style: OT.text(
                  size: wide ? 18 : 15.2,
                  weight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                utcChoice
                    ? '协调世界时 · 全球时间基准'
                    : '${controller.localPlaceName} · ${formatUtcOffset(localOffset)}',
                style: OT.text(
                  size: 12.2,
                  weight: FontWeight.w500,
                  color: ot.muted,
                  height: 1.35,
                ),
              ),
              SizedBox(height: wide ? 26 : 18),
              _HeroClock(time: time, large: wide),
              SizedBox(height: wide ? 24 : 18),
              if (active)
                const _PrimaryClockBanner()
              else
                OTPillButton(
                  key: ValueKey<String>('clock-set-primary-${choice.name}'),
                  label: '设为主时钟',
                  icon: Icons.push_pin_rounded,
                  onPressed: () => controller.setHomeClock(choice),
                  expanded: true,
                ),
            ],
          );

          final Widget side = _DetailInfoCard(
            title: '时间档案',
            rows: <_DetailInfo>[
              _DetailInfo(
                '参考地区',
                standard?.regionLine ??
                    (utcChoice
                        ? '全球时间基准 · 冰岛 · 加纳 · 葡萄牙冬季时间'
                        : controller.localPlaceName),
              ),
              _DetailInfo(
                '时区',
                utcChoice
                    ? 'UTC · Etc/UTC'
                    : '${controller.localCity.tzId} · UTC',
              ),
              _DetailInfo('日期', _detailDateLine(time)),
              _DetailInfo('夏令时', dstLine),
            ],
          );
          return _DetailViewport(hero: hero, side: side);
        },
      ),
    );
  }
}

class _CityDetailPage extends StatelessWidget {
  const _CityDetailPage({required this.controller, required this.city});

  final AppController controller;
  final City city;

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      section: '时区详情',
      child: _DetailClockBuilder(
        controller: controller,
        builder: (BuildContext context) {
          final OTPalette ot = context.ot;
          final bool wide = MediaQuery.sizeOf(context).width >= 860;
          final CityReading reading = readCity(controller, city);
          final Duration standardOffset = controller.cityStandardOffset(city);
          final TimeStandard? standard = standardForOffsetMinutes(
            standardOffset.inMinutes,
          );
          final Color dayTone = reading.isDaylight ? ot.warning : ot.info;
          final String sunrise = _clockMinuteText(reading.sunriseMinute);
          final String sunset = _clockMinuteText(reading.sunsetMinute);
          final String dstLine;
          if (reading.usesDst) {
            dstLine = reading.isDst
                ? '当前实行夏令时 · 标准偏移 ${formatUtcOffset(standardOffset)}'
                : '当前为冬令时 · 标准偏移 ${formatUtcOffset(standardOffset)}';
          } else {
            dstLine = '全年固定偏移 ${formatUtcOffset(standardOffset)} · 不实行夏令时';
          }

          final Widget hero = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                city.nameZh,
                style: OT.text(
                  size: wide ? 40 : 29,
                  weight: FontWeight.w600,
                  height: 1.08,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${city.nameEn} · ${city.countryZh}',
                style: OT.text(
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: ot.muted,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: <Widget>[
                  _DetailTag(
                    label: reading.daylightLabel,
                    icon: reading.isDaylight
                        ? Icons.wb_sunny_outlined
                        : Icons.dark_mode_outlined,
                    color: dayTone,
                  ),
                  _DetailTag(
                    label: reading.workLabel,
                    icon: Icons.work_outline,
                    filled: reading.workLabel == '工作时段',
                  ),
                  _DetailTag(label: reading.differenceText),
                  if (reading.relativeDay != null)
                    _DetailTag(label: reading.relativeDay!),
                ],
              ),
              SizedBox(height: wide ? 24 : 16),
              _HeroClock(time: reading.time, large: wide),
            ],
          );

          final Widget side = _DetailInfoCard(
            title: '时区档案',
            rows: <_DetailInfo>[
              _DetailInfo('时区标识', city.tzId),
              _DetailInfo('当前缩写', reading.abbreviation),
              _DetailInfo(
                '同偏移标准',
                standard?.label ?? '${formatUtcOffset(standardOffset)} 标准时间',
              ),
              _DetailInfo('日出 / 日落', '$sunrise / $sunset'),
              _DetailInfo('夏令时', dstLine),
            ],
          );
          return _DetailViewport(hero: hero, side: side);
        },
      ),
    );
  }
}

class _StandardDetailPage extends StatelessWidget {
  const _StandardDetailPage({required this.controller, required this.standard});

  final AppController controller;
  final TimeStandard standard;

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      section: '标准时间详情',
      child: _DetailClockBuilder(
        controller: controller,
        builder: (BuildContext context) {
          final OTPalette ot = context.ot;
          final bool wide = MediaQuery.sizeOf(context).width >= 860;
          final DateTime zoneTime = controller.nowUtc.add(standard.offset);
          final String? relativeDay = relativeDayLabel(
            zoneTime,
            controller.nowLocal,
          );
          final String difference = clockDifference(
            Duration(
              minutes:
                  standard.offsetMinutes - controller.localUtcOffset.inMinutes,
            ),
          );

          final Widget hero = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 62,
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: ot.chip,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        standard.abbreviation,
                        style: OT.text(
                          size: 14,
                          weight: FontWeight.w600,
                          height: 1,
                          numeric: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      standard.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: OT.text(
                        size: wide ? 34 : 25,
                        weight: FontWeight.w600,
                        height: 1.14,
                        letterSpacing: -0.45,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                standard.nameEn,
                style: OT.text(
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: ot.muted,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: <Widget>[
                  _DetailTag(label: difference),
                  if (relativeDay != null) _DetailTag(label: relativeDay),
                ],
              ),
              SizedBox(height: wide ? 24 : 16),
              _HeroClock(time: zoneTime, large: wide),
            ],
          );

          final Widget side = _DetailInfoCard(
            title: '标准时间档案',
            rows: <_DetailInfo>[
              _DetailInfo('标准代码', standard.abbreviation),
              _DetailInfo('固定偏移', standard.offsetLabel),
              _DetailInfo('英文名称', standard.nameEn),
              _DetailInfo('与本地时差', difference),
              _DetailInfo('代表地区', standard.regionLine),
            ],
          );
          return _DetailViewport(hero: hero, side: side);
        },
      ),
    );
  }
}

String _detailDateLine(DateTime time) {
  final DateTime date = DateTime.utc(time.year, time.month, time.day);
  final int dayOfYear = date.difference(DateTime.utc(time.year)).inDays + 1;
  return '${time.year}年${time.month}月${time.day}日 ${weekdayZh(time)} · 第 $dayOfYear 天';
}

/// Rebuilds a detail page both when the controller changes and when the wall
/// second rolls over. The shell ticker lives behind the detail route, so the
/// overlay needs its own lightweight second ticker while it is open.
class _DetailClockBuilder extends StatefulWidget {
  const _DetailClockBuilder({required this.controller, required this.builder});

  final AppController controller;
  final WidgetBuilder builder;

  @override
  State<_DetailClockBuilder> createState() => _DetailClockBuilderState();
}

class _DetailClockBuilderState extends State<_DetailClockBuilder>
    with WidgetsBindingObserver {
  Timer? _ticker;
  int _lastSecond = -1;
  bool _lifecycleResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycleResumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _lastSecond = widget.controller.nowUtc.second;
    widget.controller.addListener(_onControllerChanged);
    if (_lifecycleResumed) _startTicker();
  }

  @override
  void didUpdateWidget(covariant _DetailClockBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _lastSecond = widget.controller.nowUtc.second;
    }
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool resumed = state == AppLifecycleState.resumed;
    if (_lifecycleResumed == resumed) return;
    _lifecycleResumed = resumed;
    if (!mounted) return;
    if (resumed) {
      setState(() => _lastSecond = widget.controller.nowUtc.second);
      _startTicker();
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), _onTick);
  }

  void _onTick(Timer timer) {
    if (!mounted || !_lifecycleResumed) return;
    final int second = widget.controller.nowUtc.second;
    if (second != _lastSecond) {
      setState(() => _lastSecond = second);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

String _clockMinuteText(int? minute) {
  if (minute == null) return '—';
  return '${twoDigits((minute ~/ 60) % 24)}:${twoDigits(minute % 60)}';
}
