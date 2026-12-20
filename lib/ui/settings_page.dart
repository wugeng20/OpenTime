import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/formatting.dart';
import '../core/models.dart';
import 'actions.dart';
import 'style.dart';
import 'widgets.dart';

/// Calibration, clock choice, always-on and weather preferences.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    required this.wide,
    required this.onOpenFullscreen,
    required this.onOpenWorld,
  });

  final AppController controller;
  final bool wide;
  final VoidCallback onOpenFullscreen;
  final VoidCallback onOpenWorld;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktopLayout =
                wide && constraints.maxWidth >= OT.compactBreakpoint;
            final double bottomClearance = OT.navClearance(
              context,
              wide: desktopLayout,
            );
            return SingleChildScrollView(
              padding: desktopLayout
                  ? EdgeInsets.fromLTRB(36, 24, 36, bottomClearance)
                  : EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: OT.settingsMax),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _SettingsHeader(desktop: desktopLayout),
                      SizedBox(height: desktopLayout ? 24 : 18),
                      _mainClockSection(),
                      const SizedBox(height: 24),
                      _appearanceSection(context),
                      const SizedBox(height: 24),
                      _calibrationSection(context),
                      const SizedBox(height: 24),
                      _alwaysOnSection(context),
                      const SizedBox(height: 24),
                      _weatherWorldSection(context),
                      const SizedBox(height: 24),
                      _aboutSection(context),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _mainClockSection() {
    return _Section(
      index: '01',
      title: '主时钟',
      child: Row(
        children: <Widget>[
          Expanded(
            child: _ClockChoiceTile(
              key: const ValueKey<String>('settings-clock-local'),
              label: '本地时间',
              sublabel: controller.localPlaceName,
              time: formatHhmm(controller.nowLocal),
              selected: !controller.isUtcPrimary,
              onTap: () => controller.setHomeClock(ClockChoice.local),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ClockChoiceTile(
              key: const ValueKey<String>('settings-clock-utc'),
              label: 'UTC+0',
              sublabel: '协调世界时',
              time: formatHhmm(controller.nowUtc),
              selected: controller.isUtcPrimary,
              onTap: () => controller.setHomeClock(ClockChoice.utc),
            ),
          ),
        ],
      ),
    );
  }

  Widget _appearanceSection(BuildContext context) {
    final AppearanceMode current = controller.appearance;
    return _Section(
      index: '02',
      title: '外观',
      child: OTPlate(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '界面风格',
              style: OT.text(size: 13.5, weight: FontWeight.w600, height: 1.2),
            ),
            const SizedBox(height: 3),
            Text(
              '默认浅色。跟随系统后，OpenTime 会随设备明暗外观自动切换。',
              style: OT.text(size: 11.5, color: context.ot.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _AppearanceChoice(
                    key: const ValueKey<String>('appearance-light'),
                    label: '浅色',
                    icon: Icons.light_mode_outlined,
                    selected: current == AppearanceMode.light,
                    onTap: () => controller.setAppearance(AppearanceMode.light),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AppearanceChoice(
                    key: const ValueKey<String>('appearance-dark'),
                    label: '深色',
                    icon: Icons.dark_mode_outlined,
                    selected: current == AppearanceMode.dark,
                    onTap: () => controller.setAppearance(AppearanceMode.dark),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AppearanceChoice(
                    key: const ValueKey<String>('appearance-system'),
                    label: '跟随系统',
                    icon: Icons.brightness_auto_rounded,
                    selected: current == AppearanceMode.system,
                    onTap: () =>
                        controller.setAppearance(AppearanceMode.system),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _calibrationSection(BuildContext context) {
    final SyncReport? report = controller.report;
    final bool calibrated = report != null;
    final String title = controller.syncing
        ? '正在校准…'
        : (calibrated ? '${report.source.label} 已校准' : '尚未校准');
    return _Section(
      index: '03',
      title: '校时',
      child: OTPlate(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SyncStatusGlyph(
                  syncing: controller.syncing,
                  calibrated: calibrated,
                  failed: controller.syncError != null && !calibrated,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: OT.text(
                          size: 15,
                          weight: FontWeight.w600,
                          height: 1.2,
                          color: controller.syncing
                              ? context.ot.info
                              : calibrated
                              ? context.ot.success
                              : controller.syncError != null
                              ? context.ot.danger
                              : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        calibrated
                            ? '${report.source.label} · ${report.server}'
                            : '通过 UDP NTP 获取网络时间，失败时自动回退 HTTPS。',
                        style: OT.text(
                          size: 11.5,
                          color: context.ot.muted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (calibrated) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _MetricChip(
                    label: '偏差',
                    value: formatSignedSeconds(report.offset),
                  ),
                  _MetricChip(
                    label: '往返延迟',
                    value: formatLatency(report.roundTrip),
                  ),
                  if (report.usedFallback)
                    const _MetricChip(label: '回退', value: 'NTP → HTTPS'),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                '上次校准 ${_formatStamp(report.calibratedAtUtc.toLocal())}',
                style: OT.text(
                  size: 11.5,
                  color: context.ot.muted,
                  height: 1.3,
                  numeric: true,
                ),
              ),
            ],
            if (controller.syncError != null)
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: _ErrorNote(text: controller.syncError!),
              ),
            const SizedBox(height: 13),
            OTPillButton(
              key: const ValueKey<String>('settings-calibrate'),
              label: controller.syncing ? '正在校准…' : '立即校准时间',
              icon: controller.syncing ? null : Icons.sync_rounded,
              onPressed: controller.syncing
                  ? null
                  : () => runCalibration(context, controller),
              expanded: true,
            ),
            const SizedBox(height: 9),
            Divider(height: 1, thickness: 1, color: context.ot.lineSoft),
            const SizedBox(height: 4),
            _SwitchRow(
              title: '启动时自动校准',
              subtitle: '打开 OpenTime 时自动获取一次网络时间',
              value: controller.autoCalibrateOnStart,
              onChanged: controller.setAutoCalibrateOnStart,
            ),
            const SizedBox(height: 10),
            Divider(height: 1, thickness: 1, color: context.ot.lineSoft),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Icon(Icons.dns_outlined, size: 15, color: context.ot.muted),
                const SizedBox(width: 6),
                Text(
                  '自定义 NTP 服务',
                  style: OT.text(
                    size: 13.5,
                    weight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const Spacer(),
                Text(
                  '${controller.customNtpServers.length} 个',
                  style: OT.text(
                    size: 11.5,
                    color: context.ot.muted,
                    numeric: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '优先尝试自定义服务器，失败时回退内置 NTP 与 HTTPS。支持 host 或 host:port。',
              style: OT.text(size: 11.2, color: context.ot.muted, height: 1.45),
            ),
            for (final String server in controller.customNtpServers)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                  decoration: BoxDecoration(
                    color: context.ot.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.ot.lineSoft),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.schedule_rounded,
                        size: 15,
                        color: context.ot.muted,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          server,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OT.text(
                            size: 12.5,
                            weight: FontWeight.w500,
                            numeric: true,
                          ),
                        ),
                      ),
                      OTRoundIconButton(
                        key: ValueKey<String>('custom-ntp-remove-$server'),
                        icon: Icons.close_rounded,
                        tooltip: '移除 $server',
                        size: 28,
                        iconSize: 15,
                        onTap: () {
                          controller.removeCustomNtpServer(server);
                          final ScaffoldMessengerState messenger =
                              ScaffoldMessenger.of(context);
                          messenger.hideCurrentSnackBar();
                          messenger.showSnackBar(
                            SnackBar(content: Text('已移除 $server')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 9),
            _CustomNtpForm(controller: controller),
          ],
        ),
      ),
    );
  }

  Widget _alwaysOnSection(BuildContext context) {
    return _Section(
      index: '04',
      title: '常亮与全屏',
      child: OTPlate(
        padding: const EdgeInsets.fromLTRB(16, 6, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SwitchRow(
              title: '非全屏时保持常亮',
              subtitle: '减少查看时间时的自动熄屏',
              value: controller.alwaysOn,
              onChanged: controller.setAlwaysOn,
            ),
            Divider(height: 1, thickness: 1, color: context.ot.lineSoft),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      '沉浸式全屏时钟\n隐藏系统栏，轻触屏幕显示控制',
                      style: OT.text(
                        size: 12,
                        color: context.ot.muted,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OTPillButton(
                  key: const ValueKey<String>('settings-fullscreen'),
                  label: '进入全屏',
                  icon: Icons.fullscreen_rounded,
                  filled: false,
                  dense: true,
                  onPressed: onOpenFullscreen,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _weatherWorldSection(BuildContext context) {
    final WeatherSnapshot? weather = controller.weather;
    final String weatherTitle = weather != null
        ? '${weather.cityName} · ${temperatureText(weather.temperatureC)} ${weatherWmoLabel(weather.weatherCode)}'
        : controller.weatherLoading
        ? '正在获取当前位置天气…'
        : controller.weatherError != null
        ? '当前位置天气暂不可用'
        : '天气尚未更新';
    final String weatherMeta = weather != null
        ? '${weather.locationSource.label} · 体感 ${temperatureText(weather.feelsLikeC)} · '
              '更新 ${formatHhmm(weather.fetchedAtUtc.toLocal())}'
        : (controller.weatherError ?? '打开应用时会自动获取本地天气');
    return _Section(
      index: '05',
      title: '天气与世界时区',
      child: OTPlate(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                WeatherGlyph(weatherCode: weather?.weatherCode, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        weatherTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OT.text(
                          size: 13.5,
                          weight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        weatherMeta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: OT.text(
                          size: 11.2,
                          color:
                              weather == null && controller.weatherError != null
                              ? context.ot.danger
                              : context.ot.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OTPillButton(
                  key: const ValueKey<String>('settings-refresh-weather'),
                  label: controller.weatherLoading ? '更新中' : '刷新',
                  filled: false,
                  dense: true,
                  onPressed: controller.weatherLoading
                      ? null
                      : () => controller.refreshWeather(force: true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: context.ot.lineSoft),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '首页世界时区 · ${controller.selectedCities.length} 个',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OT.text(size: 12.5, weight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                OTPillButton(
                  label: '管理',
                  filled: false,
                  dense: true,
                  onPressed: onOpenWorld,
                ),
                const SizedBox(width: 6),
                OTPillButton(
                  label: '恢复默认',
                  filled: false,
                  dense: true,
                  onPressed: () {
                    controller.restoreDefaultCities();
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      const SnackBar(content: Text('已恢复默认世界城市')),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _aboutSection(BuildContext context) {
    return _Section(
      index: '06',
      title: '关于',
      child: OTPlate(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'OpenTime',
                        style: OT.text(
                          size: 20,
                          weight: FontWeight.w600,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '版本 1.4.4 · Flutter · MiSans',
                        style: OT.text(size: 11.5, color: context.ot.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.ot.chip,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: context.ot.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: context.ot.lineSoft),
            const SizedBox(height: 10),
            const _AboutLine(
              icon: Icons.timer_outlined,
              text: 'UTC+0 只切换 OpenTime 的主时钟，不会修改系统时间。',
            ),
            const _AboutLine(
              icon: Icons.sync_rounded,
              text: '网络校时优先 UDP NTP，失败时自动回退 HTTPS。',
            ),
            const _AboutLine(
              icon: Icons.public_rounded,
              text: '世界时区使用 IANA 时区数据库，自动处理夏令时。',
            ),
            const _AboutLine(
              icon: Icons.cloud_outlined,
              text: '天气数据来自 Open-Meteo；界面字体为小米 MiSans。',
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.desktop});

  final bool desktop;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '设置',
                style: OT.text(
                  size: desktop ? 32 : 28,
                  weight: FontWeight.w600,
                  height: 1.1,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '外观、时间与显示偏好',
                style: OT.text(
                  size: desktop ? 13 : 12,
                  color: context.ot.muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        if (desktop)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: context.ot.paper,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: context.ot.line),
            ),
            child: Text(
              'OpenTime 1.4.4',
              style: OT.text(
                size: 12,
                weight: FontWeight.w500,
                color: context.ot.muted,
              ),
            ),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.index,
    required this.title,
    required this.child,
  });

  final String index;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 3, bottom: 9),
          child: Row(
            children: <Widget>[
              Text(
                index,
                style: OT.text(
                  size: 11,
                  weight: FontWeight.w500,
                  color: context.ot.faint,
                  letterSpacing: 1.2,
                  numeric: true,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: OT.text(
                  size: 13,
                  weight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

class _ClockChoiceTile extends StatelessWidget {
  const _ClockChoiceTile({
    super.key,
    required this.label,
    required this.sublabel,
    required this.time,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String sublabel;
  final String time;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? context.ot.onInverse : context.ot.ink;
    final Color secondary = selected
        ? context.ot.onInverse.withValues(alpha: 0.66)
        : context.ot.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: '设为主时钟：$label $time',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(14, 10, 12, 11),
            decoration: BoxDecoration(
              color: selected ? context.ot.ink : context.ot.paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? context.ot.ink : context.ot.line,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OT.text(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: fg,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: context.ot.onInverse,
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      time,
                      style: OT.text(
                        size: 21,
                        weight: FontWeight.w500,
                        color: fg,
                        height: 1.05,
                        letterSpacing: -0.4,
                        numeric: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        sublabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OT.text(size: 11, color: secondary, height: 1.1),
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

class _AppearanceChoice extends StatelessWidget {
  const _AppearanceChoice({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected ? context.ot.onInverse : context.ot.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: '外观：$label',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
            decoration: BoxDecoration(
              color: selected ? context.ot.ink : context.ot.canvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? context.ot.ink : context.ot.line,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 20, color: foreground),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OT.text(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: foreground,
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

class _CustomNtpForm extends StatefulWidget {
  const _CustomNtpForm({required this.controller});

  final AppController controller;

  @override
  State<_CustomNtpForm> createState() => _CustomNtpFormState();
}

class _CustomNtpFormState extends State<_CustomNtpForm> {
  final TextEditingController _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add() {
    final String value = _text.text.trim();
    final String? error = widget.controller.addCustomNtpServer(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _text.clear();
    setState(() => _error = null);
    FocusScope.of(context).unfocus();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text('已添加自定义 NTP 服务 $value')));
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: TextField(
            key: const ValueKey<String>('custom-ntp-input'),
            controller: _text,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            style: OT.text(size: 13, numeric: true, height: 1.25),
            decoration: InputDecoration(
              hintText: 'ntp.example.com 或 host:123',
              errorText: _error,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OTPillButton(
          key: const ValueKey<String>('custom-ntp-add'),
          label: '添加',
          icon: Icons.add_rounded,
          dense: true,
          onPressed: _add,
        ),
      ],
    );
  }
}

class _SyncStatusGlyph extends StatelessWidget {
  const _SyncStatusGlyph({
    required this.syncing,
    required this.calibrated,
    this.failed = false,
  });

  final bool syncing;
  final bool calibrated;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final Color tone = syncing
        ? context.ot.info
        : calibrated
        ? context.ot.success
        : failed
        ? context.ot.danger
        : context.ot.muted;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: syncing || calibrated || failed
            ? tone.withValues(alpha: 0.12)
            : context.ot.chip,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: syncing
          ? SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 1.8, color: tone),
            )
          : Icon(
              calibrated
                  ? Icons.check_rounded
                  : failed
                  ? Icons.error_outline_rounded
                  : Icons.cloud_outlined,
              size: 18,
              color: tone,
            ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.ot.chip,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label ',
            style: OT.text(size: 10.5, color: context.ot.muted, height: 1.2),
          ),
          Text(
            value,
            style: OT.text(
              size: 11.5,
              weight: FontWeight.w600,
              height: 1.2,
              numeric: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(top: 1.5),
          child: Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: context.ot.danger,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: OT.text(size: 11.5, color: context.ot.danger, height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: OT.text(
                  size: 13.5,
                  weight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: OT.text(
                  size: 11.5,
                  color: context.ot.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _AboutLine extends StatelessWidget {
  const _AboutLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 15, color: context.ot.muted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: OT.text(size: 12, color: context.ot.muted, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatStamp(DateTime local) {
  return '${local.year}-${twoDigits(local.month)}-${twoDigits(local.day)} '
      '${formatHhmmss(local)}';
}
