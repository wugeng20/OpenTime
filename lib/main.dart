import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'core/app_controller.dart';
import 'core/models.dart';
import 'core/platform_bridge.dart';
import 'ui/shell.dart';
import 'ui/style.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  final SharedPreferences preferences = await SharedPreferences.getInstance();
  final PlatformBridge bridge = PlatformBridge();
  final AppController controller = AppController(
    preferences: preferences,
    platformBridge: bridge,
  );

  runApp(OpenTimeApp(controller: controller));

  // Let the first Flutter frame create the native window, then shape it.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(bridge.configureDesktopWindow());
  });
}

/// The app-wide ThemeMode is stored in [AppController]. When it is "system",
/// the OS brightness is observed so both Material and the Windows title bar
/// change immediately, without restarting OpenTime.
class OpenTimeApp extends StatefulWidget {
  const OpenTimeApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<OpenTimeApp> createState() => _OpenTimeAppState();
}

class _OpenTimeAppState extends State<OpenTimeApp> with WidgetsBindingObserver {
  late Brightness _platformBrightness;
  bool? _lastWindowDark;

  @override
  void initState() {
    super.initState();
    _platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangePlatformBrightness() {
    if (!mounted) return;
    setState(() {
      _platformBrightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, Widget? _) {
        final AppearanceMode appearance = widget.controller.appearance;
        final ThemeMode themeMode = switch (appearance) {
          AppearanceMode.system => ThemeMode.system,
          AppearanceMode.light => ThemeMode.light,
          AppearanceMode.dark => ThemeMode.dark,
        };
        final bool resolvedDark = switch (appearance) {
          AppearanceMode.system => _platformBrightness == Brightness.dark,
          AppearanceMode.light => false,
          AppearanceMode.dark => true,
        };
        if (_lastWindowDark != resolvedDark) {
          _lastWindowDark = resolvedDark;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            unawaited(
              widget.controller.syncWindowAppearance(dark: resolvedDark),
            );
          });
        }
        return MaterialApp(
          title: 'OpenTime',
          debugShowCheckedModeBanner: false,
          theme: OT.themeData(brightness: Brightness.light),
          darkTheme: OT.themeData(brightness: Brightness.dark),
          themeMode: themeMode,
          themeAnimationDuration: const Duration(milliseconds: 220),
          themeAnimationCurve: Curves.easeOutCubic,
          home: OpenTimeShell(controller: widget.controller),
        );
      },
    );
  }
}
