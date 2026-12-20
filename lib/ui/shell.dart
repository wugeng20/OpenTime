import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import 'calendar_page.dart';
import 'fullscreen_page.dart';
import 'home_page.dart';
import 'settings_page.dart';
import 'style.dart';
import 'widgets.dart';
import 'world_page.dart';

/// Shared app frame: a quiet brand header, the persistent bottom navigation
/// capsule, page state and the clock ticker for every page.
class OpenTimeShell extends StatefulWidget {
  const OpenTimeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<OpenTimeShell> createState() => _OpenTimeShellState();
}

class _OpenTimeShellState extends State<OpenTimeShell>
    with WidgetsBindingObserver {
  int _index = 0;
  int _lastTickBucket = 0;
  Timer? _ticker;
  bool _lifecycleResumed = true;

  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycleResumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _lastTickBucket = _tickBucket(controller.nowLocal);
    controller.addListener(_onControllerChanged);
    if (_lifecycleResumed) _startTicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.startBackgroundTasks();
    });
  }

  @override
  void didUpdateWidget(covariant OpenTimeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _lastTickBucket = _tickBucket(widget.controller.nowLocal);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  /// Ticks are only useful when the app is visible. Details and full-screen
  /// clocks sit above this route and drive their own second ticker.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool resumed = state == AppLifecycleState.resumed;
    if (_lifecycleResumed == resumed) return;
    _lifecycleResumed = resumed;
    if (resumed) {
      _startTicker();
      _refreshForNow();
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), _onTick);
  }

  /// Home needs every second. World time, settings and calendar only change
  /// their readouts once a minute (calendar: once a day), so avoid rebuilding
  /// all four tabs on every second while they are on screen.
  int _tickBucket(DateTime local) {
    return switch (_index) {
      0 => local.millisecondsSinceEpoch ~/ 1000,
      2 => local.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay,
      _ => local.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute,
    };
  }

  void _onControllerChanged() {
    if (!mounted) return;
    _lastTickBucket = _tickBucket(controller.nowLocal);
    setState(() {});
  }

  void _onTick(Timer timer) {
    _refreshForNow();
  }

  void _refreshForNow() {
    if (!mounted || !_lifecycleResumed) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final int bucket = _tickBucket(controller.nowLocal);
    if (bucket != _lastTickBucket) {
      setState(() => _lastTickBucket = bucket);
    }
  }

  void _select(int index) {
    if (_index == index) return;
    setState(() {
      _index = index;
      _lastTickBucket = _tickBucket(controller.nowLocal);
    });
  }

  Future<void> _openFullscreen() async {
    try {
      await controller.enterFullscreen();
    } on Object {
      // The in-app full screen still works when native window APIs are absent.
    }
    if (!mounted) return;
    await Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
            ) {
              return FullscreenPage(controller: controller);
            },
        transitionsBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
              Widget child,
            ) {
              return FadeTransition(opacity: animation, child: child);
            },
      ),
    );
    if (!mounted) return;
    try {
      await controller.exitFullscreen();
    } on Object {
      // Best effort: keep the rest of the app responsive.
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= OT.compactBreakpoint;
        final List<Widget> pages = <Widget>[
          HomePage(
            controller: controller,
            wide: wide,
            onOpenWorld: () => _select(1),
          ),
          WorldPage(controller: controller, wide: wide),
          CalendarPage(controller: controller),
          SettingsPage(
            controller: controller,
            wide: wide,
            onOpenFullscreen: _openFullscreen,
            onOpenWorld: () => _select(1),
          ),
        ];
        final double bottomSafe = MediaQuery.paddingOf(context).bottom;
        final double navHeight = OT.navHeight(wide);
        final double navBottom = OT.navBottom(wide);
        final double navWidth = math.min(
          wide ? 456.0 : 420.0,
          constraints.maxWidth - (wide ? 96 : 28),
        );
        return Scaffold(
          body: ColoredBox(
            color: context.ot.canvas,
            child: SafeArea(
              top: true,
              bottom: false,
              child: Column(
                children: <Widget>[
                  _AppTopBar(
                    controller: controller,
                    wide: wide,
                    onTapHome: () => _select(0),
                    onOpenFullscreen: _openFullscreen,
                  ),
                  Expanded(
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: IndexedStack(index: _index, children: pages),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              wide ? 24 : 14,
                              0,
                              wide ? 24 : 14,
                              navBottom + bottomSafe,
                            ),
                            child: Center(
                              child: _CapsuleNav(
                                selectedIndex: _index,
                                onSelect: _select,
                                navPrefix: wide ? 'desktop' : 'mobile',
                                height: navHeight,
                                width: navWidth,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppTopBar extends StatelessWidget {
  const _AppTopBar({
    required this.controller,
    required this.wide,
    required this.onTapHome,
    required this.onOpenFullscreen,
  });

  final AppController controller;
  final bool wide;
  final VoidCallback onTapHome;
  final VoidCallback onOpenFullscreen;

  @override
  Widget build(BuildContext context) {
    final Widget brand = Semantics(
      button: true,
      label: 'OpenTime，回到时间首页',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTapHome,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'OpenTime',
              style: OT.text(
                size: wide ? 19 : 20,
                weight: FontWeight.w700,
                letterSpacing: -0.55,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
    final Widget right = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SyncBadge(controller: controller),
        SizedBox(width: wide ? 12 : 8),
        OTRoundIconButton(
          key: const ValueKey<String>('header-fullscreen'),
          icon: Icons.fullscreen_rounded,
          tooltip: '进入全屏时钟',
          onTap: onOpenFullscreen,
          size: wide ? 36 : 34,
          iconSize: wide ? 18 : 17,
          filled: false,
        ),
      ],
    );

    return SizedBox(
      height: wide ? 68 : 48,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 16),
        child: wide
            ? Row(children: <Widget>[brand, const Spacer(), right])
            : Row(children: <Widget>[brand, const Spacer(), right]),
      ),
    );
  }
}

/// The one navigation surface on desktop and mobile. It is pinned to the
/// bottom of the shell and hovers above the scrolling pages. The selection
/// pill glides to its new tab with an elastic spring.
class _CapsuleNav extends StatelessWidget {
  const _CapsuleNav({
    required this.selectedIndex,
    required this.onSelect,
    required this.navPrefix,
    required this.height,
    required this.width,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String navPrefix;
  final double height;
  final double width;

  static const List<String> _labels = <String>['时间', '世界时区', '日历', '设置'];
  static const List<IconData> _icons = <IconData>[
    Icons.schedule_rounded,
    Icons.public_rounded,
    Icons.calendar_month_rounded,
    Icons.tune_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: width,
      height: height,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const double pad = 4;
          final double segment =
              (constraints.maxWidth - pad * 2) / _labels.length;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: ot.chip,
              borderRadius: BorderRadius.circular(height / 2),
              border: Border.all(color: ot.lineSoft),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: ot.shadow,
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: selectedIndex.toDouble()),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 680),
                  curve: Curves.elasticOut,
                  builder: (BuildContext context, double value, Widget? _) {
                    final double clamped = value.clamp(
                      -0.045,
                      _labels.length - 1 + 0.045,
                    );
                    return Positioned(
                      left: pad + segment * clamped,
                      top: pad,
                      bottom: pad,
                      width: segment,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: ot.inverse,
                          borderRadius: BorderRadius.circular(height / 2),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: ot.shadow,
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Row(
                  children: <Widget>[
                    for (int i = 0; i < _labels.length; i++)
                      Expanded(
                        child: _CapsuleTab(
                          key: ValueKey<String>('$navPrefix-nav-$i'),
                          icon: _icons[i],
                          label: _labels[i],
                          selected: selectedIndex == i,
                          height: height,
                          onTap: () => onSelect(i),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CapsuleTab extends StatelessWidget {
  const _CapsuleTab({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.height,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? context.ot.onInverse : context.ot.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AnimatedScale(
                      scale: selected ? 1.08 : 1,
                      duration: const Duration(milliseconds: 230),
                      curve: Curves.easeOutBack,
                      child: Icon(icon, size: 17, color: color),
                    ),
                    const SizedBox(width: 5),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      style: OT.text(
                        size: 12.5,
                        weight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: color,
                        height: 1.1,
                      ),
                      child: Text(label),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
