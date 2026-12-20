import 'dart:async';

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/calendar_info.dart';
import '../core/formatting.dart';
import '../core/models.dart';
import 'actions.dart';
import 'style.dart';

/// Immersive clock mode. The selected primary clock takes the stage, the other
/// zone becomes a small secondary readout and controls hide after a moment.
class FullscreenPage extends StatefulWidget {
  const FullscreenPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<FullscreenPage> createState() => _FullscreenPageState();
}

class _FullscreenPageState extends State<FullscreenPage>
    with WidgetsBindingObserver {
  Timer? _ticker;
  Timer? _hideTimer;
  bool _controlsVisible = true;
  int _lastSecond = 0;
  bool _lifecycleResumed = true;

  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycleResumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _lastSecond = controller.nowUtc.second;
    if (_lifecycleResumed) {
      _startTicker();
      _scheduleHide();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool resumed = state == AppLifecycleState.resumed;
    if (_lifecycleResumed == resumed) return;
    _lifecycleResumed = resumed;
    if (!mounted) return;
    if (resumed) {
      setState(() => _lastSecond = controller.nowUtc.second);
      _startTicker();
      if (_controlsVisible) _scheduleHide();
    } else {
      _ticker?.cancel();
      _ticker = null;
      _hideTimer?.cancel();
      _hideTimer = null;
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), _onTick);
  }

  void _onTick(Timer timer) {
    if (!mounted || !_lifecycleResumed) return;
    final int second = controller.nowUtc.second;
    if (second != _lastSecond) {
      setState(() => _lastSecond = second);
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!_lifecycleResumed) return;
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _controlsVisible) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _showControls() {
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    _scheduleHide();
  }

  void _close() {
    _hideTimer?.cancel();
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _close,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: OT.darkBg,
          body: AnimatedBuilder(
            animation: controller,
            builder: (BuildContext context, Widget? child) {
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool compact =
                      constraints.maxWidth < OT.compactBreakpoint;
                  final DateTime local = controller.nowLocal;
                  final DateTime utc = controller.nowUtc;
                  final DateTime primaryTime = controller.isUtcPrimary
                      ? utc
                      : local;
                  final DateTime secondaryTime = controller.isUtcPrimary
                      ? local
                      : utc;
                  final CalendarInfo info = calendarInfoFor(local);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _showControls,
                    child: SafeArea(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          compact ? 22 : 42,
                          compact ? 14 : 22,
                          compact ? 22 : 42,
                          compact ? 10 : 18,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildTopBar(context, compact),
                            const SizedBox(height: 6),
                            Expanded(
                              child: _buildScene(
                                context,
                                compact: compact,
                                local: local,
                                primaryTime: primaryTime,
                                secondaryTime: secondaryTime,
                                info: info,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, bool compact) {
    return SizedBox(
      height: compact ? 38 : 42,
      child: Row(
        children: <Widget>[
          Text(
            'OpenTime',
            style: OT.text(
              size: compact ? 18 : 20,
              weight: FontWeight.w600,
              color: OT.onDark,
              letterSpacing: -0.4,
              height: 1,
            ),
          ),
          const Spacer(),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _controlsVisible
                ? Row(
                    key: const ValueKey<String>('fullscreen-controls'),
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _DarkRoundButton(
                        key: const ValueKey<String>('fullscreen-calibrate'),
                        tooltip: '校准网络时间',
                        onTap: controller.syncing
                            ? null
                            : () {
                                _showControls();
                                runCalibration(context, controller);
                              },
                        child: controller.syncing
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.7,
                                  color: OT.onDark,
                                ),
                              )
                            : const Icon(
                                Icons.sync_rounded,
                                size: 17,
                                color: OT.onDark,
                              ),
                      ),
                      const SizedBox(width: 8),
                      _DarkRoundButton(
                        key: const ValueKey<String>('fullscreen-swap'),
                        tooltip: '切换主时钟',
                        onTap: () {
                          controller.toggleHomeClock();
                          _showControls();
                        },
                        child: const Icon(
                          Icons.swap_horiz_rounded,
                          size: 19,
                          color: OT.onDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _DarkRoundButton(
                        key: const ValueKey<String>('fullscreen-exit'),
                        tooltip: '退出全屏',
                        onTap: _close,
                        child: const Icon(
                          Icons.fullscreen_exit_rounded,
                          size: 19,
                          color: OT.onDark,
                        ),
                      ),
                    ],
                  )
                : Row(
                    key: const ValueKey<String>('fullscreen-status'),
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: OT.onDark,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '常亮全屏',
                        style: OT.text(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: OT.onDark.withValues(alpha: 0.64),
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildScene(
    BuildContext context, {
    required bool compact,
    required DateTime local,
    required DateTime primaryTime,
    required DateTime secondaryTime,
    required CalendarInfo info,
  }) {
    final Duration primaryOffset = controller.isUtcPrimary
        ? Duration.zero
        : controller.localUtcOffset;
    final Duration secondaryOffset = controller.isUtcPrimary
        ? controller.localUtcOffset
        : Duration.zero;
    final int diffMinutes = primaryOffset.inMinutes - secondaryOffset.inMinutes;
    final String relation = diffMinutes == 0
        ? '与主时钟同步'
        : diffMinutes > 0
        ? '比主时钟慢 ${_span(diffMinutes)}'
        : '比主时钟快 ${_span(-diffMinutes)}';

    final String primaryLabel = controller.isUtcPrimary
        ? 'UTC+0 · 协调世界时'
        : '${controller.localPlaceName} · ${controller.localZoneLine}';
    final String? relative = relativeDayLabel(secondaryTime, primaryTime);
    final String secondaryTitle = controller.isUtcPrimary
        ? '${controller.localPlaceName} · 本地副时区'
        : 'UTC+0 副时区';
    final String secondaryDesc = controller.isUtcPrimary
        ? '${controller.localZoneLine} · $relation'
        : '协调世界时 · $relation';

    final String dateLine = '${dateWeekZh(local)} · 农历${info.lunarMonthDay}';
    final String festivalLine = info.daysToNextFestival == 0
        ? '下一个节日 ${info.nextFestivalName} 就是今天'
        : '下一个节日 ${info.nextFestivalName} ${info.daysToNextFestival} 天后';
    final String metaLine = controller.weather == null
        ? festivalLine
        : '${weatherWmoLabel(controller.weather!.weatherCode)} '
              '${temperatureText(controller.weather!.temperatureC)} · $festivalLine';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(height: compact ? 6 : 16),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: _FullscreenPrimaryBlock(
                compact: compact,
                label: primaryLabel,
                time: primaryTime,
                dateLine: dateLine,
                metaLine: metaLine,
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.only(top: compact ? 14 : 22),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: OT.onDark.withValues(alpha: 0.14),
                width: 1,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${relative == null ? '' : '$relative · '}$secondaryTitle',
                      style: OT.text(
                        size: compact ? 12 : 15,
                        weight: FontWeight.w500,
                        color: OT.onDark.withValues(alpha: 0.86),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      secondaryDesc,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OT.text(
                        size: compact ? 11 : 14,
                        color: OT.onDark.withValues(alpha: 0.48),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                formatHhmm(secondaryTime),
                style: OT.text(
                  size: compact ? 34 : 56,
                  weight: FontWeight.w500,
                  color: OT.onDark,
                  height: 0.95,
                  letterSpacing: compact ? -1.2 : -2,
                  numeric: true,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 12 : 18),
        if (_controlsVisible)
          Text(
            _calibrationLine(controller),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: OT.text(
              size: compact ? 10.5 : 12.5,
              weight: FontWeight.w500,
              color: OT.onDark.withValues(alpha: 0.56),
              height: 1.35,
              numeric: true,
            ),
          ),
        SizedBox(height: compact ? 4 : 6),
        Text(
          _controlsVisible ? '轻触空白处 · 控件将在几秒后自动隐藏' : '轻触屏幕 · 显示控制',
          textAlign: TextAlign.center,
          style: OT.text(
            size: compact ? 10 : 11.5,
            color: OT.onDark.withValues(alpha: _controlsVisible ? 0.32 : 0.42),
            height: 1.2,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

class _FullscreenPrimaryBlock extends StatelessWidget {
  const _FullscreenPrimaryBlock({
    required this.compact,
    required this.label,
    required this.time,
    required this.dateLine,
    required this.metaLine,
  });

  final bool compact;
  final String label;
  final DateTime time;
  final String dateLine;
  final String metaLine;

  @override
  Widget build(BuildContext context) {
    final double size = compact ? 126 : 232;
    return SizedBox(
      width: compact ? 342 : 760,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: OT.text(
              size: compact ? 12.5 : 16,
              color: OT.onDark.withValues(alpha: 0.64),
              height: 1.25,
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          // Keep the display readable even when the platform has to fall back
          // to a wider system font: the large time shrinks to fit the fixed
          // stage width instead of overflowing horizontally.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  formatHhmm(time),
                  style: OT.text(
                    size: size,
                    weight: FontWeight.w500,
                    color: OT.onDark,
                    height: 0.9,
                    letterSpacing: -size * 0.045,
                    numeric: true,
                  ),
                ),
                SizedBox(width: compact ? 6 : 10),
                Padding(
                  padding: EdgeInsets.only(top: compact ? 13 : 26),
                  child: Text(
                    twoDigits(time.second),
                    style: OT.text(
                      size: compact ? 33 : 56,
                      weight: FontWeight.w500,
                      color: OT.onDark.withValues(alpha: 0.72),
                      height: 1,
                      numeric: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 15 : 18),
          Text(
            dateLine,
            textAlign: TextAlign.center,
            style: OT.text(
              size: compact ? 15 : 21,
              weight: FontWeight.w500,
              color: OT.onDark,
              height: 1.2,
            ),
          ),
          SizedBox(height: compact ? 7 : 8),
          Text(
            metaLine,
            textAlign: TextAlign.center,
            style: OT.text(
              size: compact ? 11.5 : 15,
              color: OT.onDark.withValues(alpha: 0.56),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkRoundButton extends StatelessWidget {
  const _DarkRoundButton({
    super.key,
    required this.tooltip,
    required this.child,
    required this.onTap,
  });

  final String tooltip;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: MouseRegion(
          cursor: onTap == null
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OT.onDark.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(color: OT.onDark.withValues(alpha: 0.2)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

String _calibrationLine(AppController controller) {
  if (controller.syncing) return '正在校准网络时间…';
  final report = controller.report;
  if (report == null) {
    return controller.syncError ?? '尚未校准 · 轻触右上角按钮可校准网络时间';
  }
  return '已校准 · ${report.source.label} · ${formatLatency(report.roundTrip)} · '
      '${formatHhmmss(report.calibratedAtUtc.toLocal())}';
}

String _span(int minutes) {
  final int absolute = minutes.abs();
  final int hours = absolute ~/ 60;
  final int mins = absolute % 60;
  return <String>[
    if (hours > 0) '$hours 小时',
    if (mins > 0) '$mins 分钟',
  ].join(' ');
}
