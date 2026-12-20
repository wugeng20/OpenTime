import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/calendar_info.dart';
import '../core/city_display.dart';
import '../core/formatting.dart';
import '../core/models.dart';
import 'actions.dart';
import 'detail_overlay.dart';
import 'seconds_dial.dart';
import 'style.dart';
import 'widgets.dart';

/// The "时间" tab: the local / UTC+0 pair, a compact world preview and sync.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.wide,
    required this.onOpenWorld,
  });

  final AppController controller;
  final bool wide;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    final DateTime localNow = controller.nowLocal;
    final CalendarInfo info = calendarInfoFor(localNow);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (wide && constraints.maxWidth >= OT.compactBreakpoint) {
          return _WideHome(
            controller: controller,
            info: info,
            onOpenWorld: onOpenWorld,
          );
        }
        return _CompactHome(
          controller: controller,
          info: info,
          onOpenWorld: onOpenWorld,
        );
      },
    );
  }
}

class _CompactHome extends StatelessWidget {
  const _CompactHome({
    required this.controller,
    required this.info,
    required this.onOpenWorld,
  });

  final AppController controller;
  final CalendarInfo info;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    final double bottomClearance = OT.navClearance(context, wide: false);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DateStatusLine(controller: controller),
          const SizedBox(height: 12),
          _DualClockDeck(controller: controller, wide: false),
          const SizedBox(height: 12),
          SizedBox(
            height: 88,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _WeatherCard(controller: controller, compact: true),
                ),
                const SizedBox(width: 10),
                Expanded(child: _FestivalCard(info: info, compact: true)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _SyncCard(controller: controller, compact: true),
          const SizedBox(height: 20),
          _WorldPreviewHeader(controller: controller, onOpenWorld: onOpenWorld),
          const SizedBox(height: 8),
          _WorldPreviewList(controller: controller, onOpenWorld: onOpenWorld),
        ],
      ),
    );
  }
}

class _WideHome extends StatelessWidget {
  const _WideHome({
    required this.controller,
    required this.info,
    required this.onOpenWorld,
  });

  final AppController controller;
  final CalendarInfo info;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    final DateTime localNow = controller.nowLocal;
    final double bottomClearance = OT.navClearance(context, wide: true);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(36, 24, 36, bottomClearance),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: OT.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '现在',
                    style: OT.text(
                      size: 26,
                      weight: FontWeight.w600,
                      height: 1.1,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${dateWeekZh(localNow)} · ${controller.localPlaceName} · ${controller.localZoneLine}',
                    style: OT.text(
                      size: 13.5,
                      weight: FontWeight.w500,
                      color: context.ot.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 5,
                    child: _DualClockDeck(controller: controller, wide: true),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: SizedBox(
                      height: 312,
                      child: Column(
                        children: <Widget>[
                          Expanded(
                            child: _WeatherCard(
                              controller: controller,
                              compact: false,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: _FestivalCard(info: info, compact: false),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: _SyncCard(
                              controller: controller,
                              compact: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _WideWorldStrip(controller: controller, onOpenWorld: onOpenWorld),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  'UTC+0 仅切换 OpenTime 的主时钟 · 不会修改系统时间',
                  style: OT.text(size: 12, color: context.ot.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateStatusLine extends StatelessWidget {
  const _DateStatusLine({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            '${dateWeekZh(controller.nowLocal)} · ${controller.localPlaceName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: OT.text(
              size: 13,
              weight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );
  }
}

class _DualClockDeck extends StatelessWidget {
  const _DualClockDeck({required this.controller, required this.wide});

  final AppController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final bool utcActive = controller.isUtcPrimary;
    final DateTime localNow = controller.nowLocal;
    final DateTime utcNow = localNow.toUtc();
    final Duration localOffset = controller.localUtcOffset;
    final double gap = wide ? 12 : 10;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _ClockCard(
              key: const ValueKey<String>('clock-local'),
              label: '本地',
              location:
                  '${controller.localPlaceName} · ${formatUtcOffset(localOffset)}',
              time: localNow,
              footer: dateWeekZh(localNow),
              active: !utcActive,
              compact: !wide,
              onTap: () =>
                  showClockDetail(context, controller, ClockChoice.local),
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: _ClockCard(
              key: const ValueKey<String>('clock-utc'),
              label: 'UTC+0',
              location: '协调世界时',
              time: utcNow,
              footer:
                  '比本地${utcActive ? '快' : '慢'} ${localOffset.inHours.abs()} 小时',
              active: utcActive,
              compact: !wide,
              onTap: () =>
                  showClockDetail(context, controller, ClockChoice.utc),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockCard extends StatelessWidget {
  const _ClockCard({
    super.key,
    required this.label,
    required this.location,
    required this.time,
    required this.footer,
    required this.active,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final String location;
  final DateTime time;
  final String footer;
  final bool active;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final Color foreground = active ? ot.onInverse : ot.ink;
    final Color secondary = active ? ot.inverseMuted : ot.muted;
    final Color accent = active ? ot.onInverse : ot.ink;
    final double scale = compact ? 1.0 : 1.18;
    final double radius = compact ? 23 : 28;
    final String hours = twoDigits(time.hour);
    final String minutes = twoDigits(time.minute);
    final String seconds = twoDigits(time.second);
    final String timeText = '$hours:$minutes:$seconds';

    return Semantics(
      button: true,
      label: '$label $timeText，点按卡片打开全屏时钟详情',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.fromLTRB(
            18 * scale,
            16 * scale,
            18 * scale,
            14 * scale,
          ),
          decoration: BoxDecoration(
            color: active ? ot.inverse : ot.paper,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: active ? Colors.transparent : ot.line,
              width: 1,
            ),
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
                        Text(
                          label,
                          style: OT.text(
                            size: 17 * scale,
                            weight: FontWeight.w700,
                            color: foreground,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 4 * scale),
                        Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OT.text(
                            size: 12 * scale,
                            weight: FontWeight.w500,
                            color: secondary,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 23 * scale,
                    height: 23 * scale,
                    decoration: BoxDecoration(
                      color: active ? ot.onInverse : Colors.transparent,
                      shape: BoxShape.circle,
                      border: active
                          ? null
                          : Border.all(color: ot.line, width: 1.2),
                    ),
                    child: active
                        ? Icon(
                            Icons.check_rounded,
                            size: 15 * scale,
                            color: ot.inverse,
                          )
                        : null,
                  ),
                ],
              ),
              SizedBox(height: compact ? 13 : 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _TwoLineDigits(
                          hour: hours,
                          minute: minutes,
                          color: foreground,
                          fontSize: compact ? 72 : 112,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  SecondsDial(
                    key: ValueKey<String>(
                      'seconds-${label == '本地' ? 'local' : 'utc'}',
                    ),
                    second: time.second,
                    diameter: compact ? 60 : 100,
                    fontSize: compact ? 24 : 36,
                    foreground: accent,
                    dim: accent.withValues(alpha: 0.24),
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(height: compact ? 8 : 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          footer,
                          maxLines: 1,
                          softWrap: false,
                          style: OT.text(
                            size: 12.3 * scale,
                            weight: FontWeight.w500,
                            color: secondary,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    Icons.open_in_full_rounded,
                    color: secondary,
                    size: compact ? 12 : 14,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TwoLineDigits extends StatelessWidget {
  const _TwoLineDigits({
    required this.hour,
    required this.minute,
    required this.color,
    required this.fontSize,
  });

  final String hour;
  final String minute;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = OT.text(
      size: fontSize,
      weight: FontWeight.w500,
      color: color,
      height: 0.86,
      letterSpacing: -fontSize * 0.045,
      numeric: true,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(hour, maxLines: 1, softWrap: false, style: style),
        Text(minute, maxLines: 1, softWrap: false, style: style),
      ],
    );
  }
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.controller, required this.compact});

  final AppController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final WeatherSnapshot? weather = controller.weather;
    final OTPalette ot = context.ot;
    final bool loading = controller.weatherLoading;
    final bool failed = controller.weatherError != null && weather == null;
    final String heading = weather == null
        ? (loading ? '正在获取当前位置…' : '当前位置 · 天气')
        : '${weather.cityName} · ${weather.locationSource.label}';
    final Color headingColor = failed ? ot.danger : ot.muted;
    final String primary = weather != null
        ? '${temperatureText(weather.temperatureC)} ${weatherWmoLabel(weather.weatherCode)}'
        : loading
        ? '更新中…'
        : failed
        ? '点按重试'
        : '尚未更新';
    final String semantic = weather != null
        ? '${weather.cityName}天气，${temperatureText(weather.temperatureC)}，'
              '${weatherWmoLabel(weather.weatherCode)}，来源${weather.locationSource.label}'
        : failed
        ? '当前位置天气获取失败，点按重试'
        : '当前位置天气，$primary';

    return Tooltip(
      message: failed ? (controller.weatherError ?? '天气暂时不可用') : '点按更新当前位置天气',
      waitDuration: const Duration(milliseconds: 500),
      child: OTPlate(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 10 : 12,
        ),
        onTap: loading ? null : () => controller.refreshWeather(force: true),
        semanticLabel: semantic,
        child: Row(
          children: <Widget>[
            WeatherGlyph(
              weatherCode: weather?.weatherCode,
              size: compact ? 32 : 40,
            ),
            SizedBox(width: compact ? 8 : 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OT.text(
                      size: compact ? 10.5 : 12.5,
                      weight: FontWeight.w500,
                      color: headingColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (weather != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          temperatureText(weather.temperatureC),
                          style: OT.text(
                            size: compact ? 23 : 27,
                            weight: FontWeight.w500,
                            height: 1.05,
                            letterSpacing: -0.5,
                            numeric: true,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            weatherWmoLabel(weather.weatherCode),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: OT.text(
                              size: compact ? 13 : 15,
                              weight: FontWeight.w600,
                              height: 1.05,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      primary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OT.text(
                        size: compact ? 16 : 18,
                        weight: FontWeight.w500,
                        color: failed
                            ? ot.danger
                            : loading
                            ? ot.info
                            : ot.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FestivalCard extends StatelessWidget {
  const _FestivalCard({required this.info, required this.compact});

  final CalendarInfo info;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool today = info.daysToNextFestival <= 0;
    return OTPlate(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 13 : 16,
        vertical: compact ? 10 : 12,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '农历${info.lunarMonthDay} · 下一节日',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: OT.text(
              size: compact ? 10.5 : 12.5,
              weight: FontWeight.w500,
              color: context.ot.muted,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: Text(
                  info.nextFestivalName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OT.text(
                    size: compact ? 21 : 25,
                    weight: FontWeight.w600,
                    height: 1.08,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                today ? '就是今天' : '${info.daysToNextFestival} 天后',
                maxLines: 1,
                style: OT.text(
                  size: compact ? 11.5 : 13,
                  weight: FontWeight.w500,
                  color: context.ot.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.controller, required this.compact});

  final AppController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final SyncReport? report = controller.report;
    final String title = controller.syncing
        ? '正在校准…'
        : (report != null ? '${report.source.label} 已校准' : '尚未校准');
    final String? detail = controller.syncError;
    final OTPalette ot = context.ot;
    final Widget leading;
    if (controller.syncing) {
      leading = Container(
        width: compact ? 28 : 32,
        height: compact ? 28 : 32,
        decoration: BoxDecoration(
          color: ot.info.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 1.8, color: ot.info),
        ),
      );
    } else if (report != null) {
      leading = Container(
        width: compact ? 28 : 32,
        height: compact ? 28 : 32,
        decoration: BoxDecoration(
          color: ot.success.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.check_rounded,
          size: compact ? 16 : 18,
          color: ot.success,
        ),
      );
    } else if (detail != null) {
      leading = Container(
        width: compact ? 28 : 32,
        height: compact ? 28 : 32,
        decoration: BoxDecoration(
          color: ot.danger.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.error_outline_rounded,
          size: compact ? 17 : 19,
          color: ot.danger,
        ),
      );
    } else {
      leading = Container(
        width: compact ? 28 : 32,
        height: compact ? 28 : 32,
        decoration: BoxDecoration(color: ot.chip, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Icon(
          Icons.sync_rounded,
          size: compact ? 15 : 17,
          color: ot.muted,
        ),
      );
    }

    return OTPlate(
      onTap: controller.syncing
          ? null
          : () => runCalibration(context, controller),
      semanticLabel: '网络校准时间，$title',
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 16,
        compact ? 9 : 13,
        compact ? 10 : 14,
        compact ? 9 : 13,
      ),
      child: Row(
        children: <Widget>[
          leading,
          SizedBox(width: compact ? 8 : 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OT.text(
                    size: compact ? 12.5 : 14.5,
                    weight: FontWeight.w600,
                    height: 1.2,
                    color: controller.syncing
                        ? ot.info
                        : report != null
                        ? ot.success
                        : detail != null
                        ? ot.danger
                        : null,
                  ),
                ),
                if (detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      detail,
                      maxLines: compact ? 2 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: OT.text(
                        size: compact ? 10.5 : 11.5,
                        height: 1.25,
                        color: ot.danger,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (report != null)
            Text(
              '${formatLatency(report.roundTrip)} · ${formatHhmmss(report.calibratedAtUtc.toLocal())}',
              maxLines: 1,
              style: OT.text(
                size: compact ? 11 : 12.5,
                weight: FontWeight.w500,
                color: context.ot.muted,
                numeric: true,
              ),
            )
          else if (!controller.syncing)
            Text(
              '点按校准',
              style: OT.text(
                size: compact ? 11 : 12.5,
                weight: FontWeight.w500,
                color: context.ot.muted,
              ),
            ),
          SizedBox(width: compact ? 6 : 8),
          Icon(
            Icons.refresh_rounded,
            size: compact ? 17 : 19,
            color: controller.syncing ? ot.info : ot.muted,
          ),
        ],
      ),
    );
  }
}

class _WorldPreviewHeader extends StatelessWidget {
  const _WorldPreviewHeader({
    required this.controller,
    required this.onOpenWorld,
  });

  final AppController controller;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    final int count = controller.selectedCities.length;
    return Row(
      children: <Widget>[
        Text(
          '世界时区',
          style: OT.text(
            size: 14.5,
            weight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
        const Spacer(),
        Semantics(
          button: true,
          label: '查看全部世界时区',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: const ValueKey<String>('world-preview-all'),
              behavior: HitTestBehavior.opaque,
              onTap: onOpenWorld,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '全部 $count 个',
                      style: OT.text(
                        size: 12.5,
                        weight: FontWeight.w500,
                        color: context.ot.muted,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: context.ot.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WorldPreviewList extends StatelessWidget {
  const _WorldPreviewList({
    required this.controller,
    required this.onOpenWorld,
  });

  final AppController controller;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    final List<City> cities = controller.selectedCities.take(3).toList();
    if (cities.isEmpty) {
      return OTPlate(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '还没有星标城市，去世界时区挑一个。',
                style: OT.text(
                  size: 12.5,
                  color: context.ot.muted,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(width: 10),
            OTPillButton(
              label: '去添加',
              icon: Icons.add_rounded,
              dense: true,
              onPressed: onOpenWorld,
            ),
          ],
        ),
      );
    }
    return OTPlate(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < cities.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: context.ot.lineSoft,
                indent: 56,
                endIndent: 14,
              ),
            _PreviewRow(
              reading: readCity(controller, cities[i]),
              onTap: onOpenWorld,
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.reading, required this.onTap});

  final CityReading reading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final City city = reading.city;
    final Color daylightTone = reading.isDaylight
        ? context.ot.warning
        : context.ot.info;
    return Semantics(
      button: true,
      label:
          '${city.nameZh} ${formatHhmm(reading.time)}，${reading.relativeDay ?? ''} ${reading.zoneLine}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: daylightTone.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    reading.isDaylight
                        ? Icons.wb_sunny_outlined
                        : Icons.dark_mode_outlined,
                    size: 16,
                    color: daylightTone,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        city.nameZh,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OT.text(
                          size: 16,
                          weight: FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${city.countryZh} · ${reading.zoneLine}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OT.text(
                          size: 11.5,
                          color: context.ot.muted,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (reading.relativeDay != null)
                      Text(
                        reading.relativeDay!,
                        style: OT.text(
                          size: 9.5,
                          weight: FontWeight.w600,
                          color: context.ot.muted,
                          height: 1.1,
                        ),
                      ),
                    Text(
                      formatHhmm(reading.time),
                      style: OT.text(
                        size: 23,
                        weight: FontWeight.w500,
                        height: 1.05,
                        letterSpacing: -0.5,
                        numeric: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WideWorldStrip extends StatelessWidget {
  const _WideWorldStrip({required this.controller, required this.onOpenWorld});

  final AppController controller;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    final List<City> selected = controller.selectedCities;
    return OTPlate(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: <Widget>[
          Text(
            '世界时区',
            style: OT.text(
              size: 13.5,
              weight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: selected.isEmpty
                ? Text(
                    '还没有星标城市',
                    style: OT.text(size: 12.5, color: context.ot.muted),
                  )
                : Row(
                    children: <Widget>[
                      for (final City city in selected.take(4))
                        Expanded(
                          child: _WideCityCell(
                            reading: readCity(controller, city),
                            onTap: onOpenWorld,
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: '查看全部世界时区',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                key: const ValueKey<String>('wide-world-all'),
                behavior: HitTestBehavior.opaque,
                onTap: onOpenWorld,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '全部 ${selected.length} 个',
                        style: OT.text(
                          size: 12.5,
                          weight: FontWeight.w500,
                          color: context.ot.muted,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: context.ot.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WideCityCell extends StatelessWidget {
  const _WideCityCell({required this.reading, required this.onTap});

  final CityReading reading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget chip = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          reading.isDaylight
              ? Icons.wb_sunny_outlined
              : Icons.dark_mode_outlined,
          size: 15,
          color: reading.isDaylight ? context.ot.warning : context.ot.info,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            reading.city.nameZh,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: OT.text(size: 13.5, weight: FontWeight.w600, height: 1.1),
          ),
        ),
        const SizedBox(width: 6),
        if (reading.relativeDay != null) ...<Widget>[
          Text(
            reading.relativeDay!,
            style: OT.text(
              size: 9.5,
              weight: FontWeight.w500,
              color: context.ot.muted,
              height: 1.1,
            ),
          ),
          const SizedBox(width: 3),
        ],
        Text(
          formatHhmm(reading.time),
          style: OT.text(
            size: 16.5,
            weight: FontWeight.w500,
            height: 1.05,
            letterSpacing: -0.2,
            numeric: true,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      label: '${reading.city.nameZh} ${formatHhmm(reading.time)}，查看世界时区',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: chip,
          ),
        ),
      ),
    );
  }
}
