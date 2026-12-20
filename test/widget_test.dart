import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opentime/core/app_controller.dart';
import 'package:opentime/core/formatting.dart';
import 'package:opentime/core/location_service.dart';
import 'package:opentime/core/models.dart';
import 'package:opentime/core/platform_bridge.dart';
import 'package:opentime/core/time_standards.dart';
import 'package:opentime/core/time_sync.dart';
import 'package:opentime/core/weather_service.dart';
import 'package:opentime/main.dart';
import 'package:opentime/ui/style.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

class _FakeProbe implements TimeProbe {
  _FakeProbe({this.failNtp = false});

  final bool failNtp;
  int ntpCalls = 0;
  int httpsCalls = 0;
  final List<String> ntpAttempts = <String>[];

  SyncReport _report(TimeSource source, String server) => SyncReport(
    source: source,
    server: server,
    offset: const Duration(milliseconds: 125),
    roundTrip: const Duration(milliseconds: 32),
    calibratedAtUtc: DateTime.utc(2026, 12, 19, 13, 41, 36, 125),
    usedFallback: source == TimeSource.https,
  );

  @override
  Future<SyncReport> queryNtp(String server) async {
    ntpCalls++;
    ntpAttempts.add(server);
    if (failNtp) throw const TimeSyncException('ntp offline');
    return _report(TimeSource.ntp, server);
  }

  @override
  Future<SyncReport> queryHttps() async {
    httpsCalls++;
    return _report(TimeSource.https, 'timeapi.io');
  }
}

class _FakeWeather extends WeatherService {
  _FakeWeather({this.fail = false});

  bool fail;
  int calls = 0;

  @override
  Future<WeatherSnapshot> fetchAt({
    required String cityName,
    required double latitude,
    required double longitude,
  }) async {
    calls++;
    if (fail) throw const WeatherException('天气服务暂时无法连接');
    return WeatherSnapshot(
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
      temperatureC: 8,
      feelsLikeC: 6,
      highC: 10,
      lowC: 2,
      weatherCode: 0,
      fetchedAtUtc: DateTime.utc(2026, 12, 19, 13, 41),
    );
  }
}

class _FakeLocation implements WeatherLocationProvider {
  _FakeLocation({
    this.fail = false,
    this.label = '上海',
    this.kind = WeatherLocationKind.device,
  });

  final bool fail;
  final String label;
  final WeatherLocationKind kind;
  int calls = 0;
  bool closed = false;

  @override
  Future<WeatherLocation> current() async {
    calls++;
    if (fail) {
      throw const LocationException('无法获取当前位置，IP 近似定位也暂时不可用。');
    }
    return WeatherLocation(
      label: label,
      latitude: 31.2304,
      longitude: 121.4737,
      kind: kind,
    );
  }

  @override
  void close() {
    closed = true;
  }
}

class _FakeBridge extends PlatformBridge {
  bool fullscreen = false;
  bool awake = false;
  int fullscreenCalls = 0;

  @override
  Future<void> configureDesktopWindow() async {}

  @override
  Future<void> setFullscreen(bool enabled) async {
    fullscreenCalls++;
    fullscreen = enabled;
  }

  @override
  Future<void> setKeepAwake(bool enabled) async {
    awake = enabled;
  }
}

class _Env {
  _Env(
    this.controller,
    this.prefs,
    this.probe,
    this.weather,
    this.location,
    this.bridge,
  );

  final AppController controller;
  final SharedPreferences prefs;
  final _FakeProbe probe;
  final _FakeWeather weather;
  final _FakeLocation location;
  final _FakeBridge bridge;
}

Future<_Env> _makeEnv({
  bool failNtp = false,
  bool failWeather = false,
  bool failLocation = false,
  DateTime Function()? now,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final _FakeProbe probe = _FakeProbe(failNtp: failNtp);
  final _FakeWeather weather = _FakeWeather(fail: failWeather);
  final _FakeLocation location = _FakeLocation(
    fail: failLocation,
    label: '上海',
    kind: WeatherLocationKind.device,
  );
  final _FakeBridge bridge = _FakeBridge();
  final AppController controller = AppController(
    preferences: prefs,
    timeSyncService: TimeSyncService(
      probe: probe,
      ntpTimeout: const Duration(milliseconds: 50),
    ),
    weatherService: weather,
    locationProvider: location,
    platformBridge: bridge,
    now: now ?? () => DateTime(2026, 12, 19, 21, 41, 36),
  );
  return _Env(controller, prefs, probe, weather, location, bridge);
}

Future<void> _pumpOpenTime(
  WidgetTester tester,
  _Env env, {
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(OpenTimeApp(controller: env.controller));
  await _pumpBriefly(tester);
}

Future<void> _pumpBriefly(WidgetTester tester) async {
  await tester.pump();
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _dispose(WidgetTester tester, _Env env) async {
  // Unmount first so the shell's periodic ticker is cancelled.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  env.controller.dispose();
}

Future<void> _tapNav(WidgetTester tester, int index) async {
  await tester.tap(find.byKey(ValueKey<String>('mobile-nav-$index')));
  await tester.pump(const Duration(milliseconds: 280));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('home calibrates on start and shows both clocks', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    expect(env.controller.isCalibrated, isTrue);
    expect(env.probe.ntpCalls, 1);
    expect(env.controller.report!.source, TimeSource.ntp);
    expect(env.weather.calls, 1);
    expect(env.bridge.awake, isTrue, reason: 'always-on defaults to true');

    expect(find.text('OpenTime'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('clock-local')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('clock-utc')), findsOneWidget);
    // The dual-clock cards deliberately break “21:41” into two oversized rows.
    // They are located by key above; here we also confirm both values made it
    // into the tree in their split form.
    expect(find.text(twoDigits(env.controller.nowLocal.hour)), findsWidgets);
    expect(find.text(twoDigits(env.controller.nowLocal.minute)), findsWidgets);
    expect(find.text(twoDigits(env.controller.nowUtc.hour)), findsWidgets);
    expect(find.text(twoDigits(env.controller.nowUtc.minute)), findsWidgets);
    expect(find.text('NTP 已校准'), findsOneWidget);
    expect(find.textContaining('8°'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('world-preview-all')),
      findsOneWidget,
    );

    await _dispose(tester, env);
  });

  testWidgets('home clock cards expand and set the primary time explicitly', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    expect(env.controller.isUtcPrimary, isFalse);
    await tester.tap(find.byKey(const ValueKey<String>('clock-utc')));
    await _pumpBriefly(tester);

    expect(
      env.controller.isUtcPrimary,
      isFalse,
      reason: 'opening a clock must not silently change the primary clock',
    );
    expect(find.text('时钟详情'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('detail-close')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('clock-set-primary-utc')),
      findsOneWidget,
    );
    final Finder setUtc = find.byKey(
      const ValueKey<String>('clock-set-primary-utc'),
    );
    await tester.ensureVisible(setUtc);
    await tester.pump();
    await tester.tap(setUtc);
    await _pumpBriefly(tester);
    expect(env.controller.isUtcPrimary, isTrue);
    expect(env.prefs.getString('homeClock'), 'utc');
    expect(find.text('当前主时钟'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('clock-set-primary-utc')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    expect(find.text('时钟详情'), findsNothing);
    expect(find.text('UTC+0'), findsWidgets);

    final Finder localCard = find.byKey(const ValueKey<String>('clock-local'));
    await tester.tap(localCard);
    await _pumpBriefly(tester);
    final Finder setLocal = find.byKey(
      const ValueKey<String>('clock-set-primary-local'),
    );
    await tester.ensureVisible(setLocal);
    await tester.pump();
    await tester.tap(setLocal);
    await _pumpBriefly(tester);
    expect(env.controller.isUtcPrimary, isFalse);
    expect(env.prefs.getString('homeClock'), 'local');
    expect(find.text('当前主时钟'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    expect(find.text('本地时间'), findsNothing);

    await _dispose(tester, env);
  });

  testWidgets('world page searches, filters and stars a city', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    expect(
      find.byKey(const ValueKey<String>('world-search')).hitTestable(),
      findsNothing,
      reason: 'world page is kept in an IndexedStack but hidden on home',
    );
    await _tapNav(tester, 1);
    expect(
      find.byKey(const ValueKey<String>('world-search')).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('filter-all')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey<String>('world-search')),
      '雷克',
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('world-card-reykjavik')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('world-card-paris')),
      findsNothing,
    );
    expect(env.controller.isCitySelected('reykjavik'), isFalse);

    await tester.tap(find.byKey(const ValueKey<String>('star-reykjavik')));
    await tester.pump(const Duration(milliseconds: 200));

    expect(env.controller.isCitySelected('reykjavik'), isTrue);
    expect(
      env.controller.selectedCities.map((City city) => city.id),
      contains('reykjavik'),
    );

    await _dispose(tester, env);
  });

  testWidgets('settings selects UTC+0 as the primary clock', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    await _tapNav(tester, 3);
    final Finder utcTile = find.byKey(
      const ValueKey<String>('settings-clock-utc'),
    );
    await tester.ensureVisible(utcTile);
    await tester.pump();
    expect(utcTile.hitTestable(), findsOneWidget);

    await tester.tap(utcTile);
    await tester.pump(const Duration(milliseconds: 200));

    expect(env.controller.isUtcPrimary, isTrue);
    expect(env.prefs.getString('homeClock'), 'utc');
    expect(env.weather.calls, 1);

    await _dispose(tester, env);
  });

  testWidgets('fullscreen opens, auto-hides controls, wakes again and exits', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    await tester.tap(find.byKey(const ValueKey<String>('header-fullscreen')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(env.bridge.fullscreen, isTrue);
    expect(env.bridge.awake, isTrue);
    expect(
      find.byKey(const ValueKey<String>('fullscreen-exit')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('fullscreen-swap')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey<String>('fullscreen-exit')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('fullscreen-status')),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(195, 360));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const ValueKey<String>('fullscreen-exit')).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('fullscreen-exit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 50));

    expect(env.bridge.fullscreen, isFalse);
    expect(env.controller.isFullscreen, isFalse);
    expect(
      env.bridge.awake,
      isTrue,
      reason: 'always-on keeps wakelock after exit',
    );
    expect(
      find.byKey(const ValueKey<String>('header-fullscreen')).hitTestable(),
      findsOneWidget,
    );

    await _dispose(tester, env);
  });

  testWidgets('desktop layout fits 1280x800 and switches sections', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env, size: const Size(1280, 800));
    expect(tester.takeException(), isNull);

    expect(
      find.byKey(const ValueKey<String>('desktop-nav-1')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('wide-world-all')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('header-fullscreen')).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('desktop-nav-1')));
    await tester.pump(const Duration(milliseconds: 280));
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey<String>('world-search')).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('desktop-nav-2')));
    await tester.pump(const Duration(milliseconds: 280));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    expect(find.text('本月一览'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('calendar-day-2026-12-19')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('desktop-nav-3')));
    await tester.pump(const Duration(milliseconds: 280));
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey<String>('settings-clock-utc')).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('desktop-nav-0')));
    await tester.pump(const Duration(milliseconds: 280));
    expect(tester.takeException(), isNull);

    await _dispose(tester, env);
  });

  testWidgets('desktop layout survives the 1120x760 minimum window size', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env, size: const Size(1120, 760));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('desktop-nav-1')));
    await tester.pump(const Duration(milliseconds: 280));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('desktop-nav-3')));
    await tester.pump(const Duration(milliseconds: 280));
    expect(tester.takeException(), isNull);

    await _dispose(tester, env);
  });

  testWidgets('a failed first calibration can be retried from the sync card', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv(failNtp: true);
    await _pumpOpenTime(tester, env);

    // The fake HTTPS fallback succeeds, so this should be a calibrated HTTPS
    // report; the visible label records the fallback source.
    expect(env.controller.isCalibrated, isTrue);
    expect(env.controller.report!.source, TimeSource.https);
    expect(env.controller.report!.usedFallback, isTrue);
    expect(env.probe.httpsCalls, 1);
    expect(find.text('HTTPS 已校准'), findsOneWidget);

    await _dispose(tester, env);
  });

  testWidgets('weather failure is non-fatal and keeps the clock usable', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv(failWeather: true);
    await _pumpOpenTime(tester, env);

    expect(env.controller.isCalibrated, isTrue);
    expect(env.controller.weather, isNull);
    expect(env.controller.weatherError, isNotNull);
    expect(find.byKey(const ValueKey<String>('clock-local')), findsOneWidget);
    expect(find.text('OpenTime'), findsOneWidget);

    await _dispose(tester, env);
  });

  testWidgets('appearance defaults to light and switches to dark and system', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    expect(env.controller.appearance, AppearanceMode.light);
    expect(env.prefs.getString('appearance'), isNull);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    final Finder homeClock = find.byKey(
      const ValueKey<String>('clock-local'),
      skipOffstage: false,
    );
    expect(Theme.of(tester.element(homeClock)).brightness, Brightness.light);

    await _tapNav(tester, 3);
    final Finder darkChoice = find.byKey(
      const ValueKey<String>('appearance-dark'),
    );
    await tester.ensureVisible(darkChoice);
    await tester.pump();
    await tester.tap(darkChoice);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(env.controller.appearance, AppearanceMode.dark);
    expect(env.prefs.getString('appearance'), 'dark');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(Theme.of(tester.element(homeClock)).brightness, Brightness.dark);
    final ThemeData darkTheme = Theme.of(tester.element(homeClock));
    expect(darkTheme.extension<OTPalette>()!.ink, OTPalette.dark.ink);
    expect(darkTheme.extension<OTPalette>()!.paper, OTPalette.dark.paper);

    final Finder systemChoice = find.byKey(
      const ValueKey<String>('appearance-system'),
    );
    await tester.ensureVisible(systemChoice);
    await tester.pump();
    await tester.tap(systemChoice);
    await tester.pump(const Duration(milliseconds: 300));
    expect(env.controller.appearance, AppearanceMode.system);
    expect(env.prefs.getString('appearance'), 'system');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(Theme.of(tester.element(homeClock)).brightness, Brightness.dark);

    await _dispose(tester, env);
  });

  testWidgets('settings adds, normalises and removes a custom NTP server', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);
    await _tapNav(tester, 3);

    final Finder input = find.byKey(const ValueKey<String>('custom-ntp-input'));
    final Finder add = find.byKey(const ValueKey<String>('custom-ntp-add'));
    await tester.ensureVisible(input);
    await tester.pump();

    await tester.enterText(input, 'not a host');
    // ensureVisible may align the form with the very top of the viewport, where
    // the button's centre is clipped. Scroll back down a little so it is fully
    // hit-testable before tapping.
    await tester.drag(
      find.byType(SingleChildScrollView).hitTestable(),
      const Offset(0, 160),
    );
    await tester.pump();
    await tester.tap(add);
    await tester.pump();
    expect(env.controller.customNtpServers, isEmpty);
    expect(find.textContaining('请输入主机名或主机名:端口'), findsOneWidget);

    await tester.enterText(input, ' Time.Example.com ');
    await tester.tap(add);
    await tester.pump();
    expect(env.controller.customNtpServers, <String>['time.example.com']);
    expect(env.prefs.getStringList('customNtpServers'), <String>[
      'time.example.com',
    ]);
    expect(
      find.byKey(const ValueKey<String>('custom-ntp-remove-time.example.com')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    final Finder remove = find.byKey(
      const ValueKey<String>('custom-ntp-remove-time.example.com'),
    );
    await tester.ensureVisible(remove);
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView).hitTestable(),
      const Offset(0, 160),
    );
    await tester.pump();
    await tester.tap(remove);
    await tester.pump();
    expect(env.controller.customNtpServers, isEmpty);
    expect(env.prefs.getStringList('customNtpServers'), isEmpty);

    await _dispose(tester, env);
  });

  testWidgets(
    'weather card shows the location source and retries after failure',
    (WidgetTester tester) async {
      final _Env env = await _makeEnv(failWeather: true);
      await _pumpOpenTime(tester, env);

      expect(env.controller.weather, isNull);
      expect(env.controller.weatherError, isNotNull);
      expect(find.text('点按重试'), findsOneWidget);

      env.weather.fail = false;
      await tester.tap(find.text('点按重试'));
      await tester.pump();
      await _pumpBriefly(tester);
      expect(env.location.calls, 2);
      expect(env.controller.weather, isNotNull);
      expect(
        env.controller.weather!.locationSource,
        WeatherLocationKind.device,
      );
      expect(find.text('上海 · 设备定位'), findsOneWidget);
      expect(find.textContaining('8°'), findsWidgets);

      await _dispose(tester, env);
    },
  );

  testWidgets('a failed initial weather load retries once automatically', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv(failWeather: true);
    await _pumpOpenTime(tester, env);

    expect(env.controller.weather, isNull);
    expect(env.controller.weatherError, isNotNull);
    expect(env.weather.calls, 1);
    expect(find.text('点按重试'), findsOneWidget);

    env.weather.fail = false;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await _pumpBriefly(tester);

    expect(env.weather.calls, 2);
    expect(env.controller.weatherError, isNull);
    expect(env.controller.weather, isNotNull);
    expect(find.text('点按重试'), findsNothing);
    expect(find.text('上海 · 设备定位'), findsOneWidget);

    await _dispose(tester, env);
  });

  testWidgets(
    'home shows seconds and the floating capsule overlays its viewport',
    (WidgetTester tester) async {
      final _Env env = await _makeEnv();
      await _pumpOpenTime(tester, env);

      for (final String key in <String>['seconds-local', 'seconds-utc']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey<String>(key)),
            matching: find.text('36'),
          ),
          findsOneWidget,
          reason: '$key should show the current second',
        );
      }

      for (int index = 0; index < 4; index++) {
        expect(
          find.byKey(ValueKey<String>('mobile-nav-$index')).hitTestable(),
          findsOneWidget,
        );
      }

      final Rect homeTab = tester.getRect(
        find.byKey(const ValueKey<String>('mobile-nav-0')),
      );
      expect(homeTab.top, greaterThan(730));
      expect(homeTab.bottom, lessThanOrEqualTo(844));

      // The capsule is a true overlay: the shell does not reserve a band for
      // it; instead each scrollable adds bottom clearance.
      final Finder homeScroll = find.byType(SingleChildScrollView).first;
      final SingleChildScrollView scroll = tester.widget<SingleChildScrollView>(
        homeScroll,
      );
      final EdgeInsets scrollPadding = scroll.padding!.resolve(
        Directionality.of(tester.element(homeScroll)),
      );
      expect(
        scrollPadding.bottom,
        greaterThanOrEqualTo(OT.navHeight(false) + OT.navBottom(false)),
      );

      await tester.tap(find.byKey(const ValueKey<String>('mobile-nav-1')));
      await tester.pump(const Duration(milliseconds: 700));
      final Rect worldTab = tester.getRect(
        find.byKey(const ValueKey<String>('mobile-nav-1')),
      );
      expect(worldTab.top, closeTo(homeTab.top, 0.1));
      expect(worldTab.bottom, closeTo(homeTab.bottom, 0.1));

      await tester.tap(find.byKey(const ValueKey<String>('mobile-nav-2')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      final Finder calendarScroll = find.byKey(
        const PageStorageKey<String>('calendar-scroll'),
      );
      expect(
        tester.getRect(calendarScroll).bottom,
        greaterThan(homeTab.bottom),
      );
      final SingleChildScrollView calendarView = tester
          .widget<SingleChildScrollView>(calendarScroll);
      expect(
        calendarView.padding!
            .resolve(Directionality.of(tester.element(calendarScroll)))
            .bottom,
        greaterThanOrEqualTo(OT.navHeight(false) + OT.navBottom(false)),
      );
      expect(tester.takeException(), isNull);

      await _dispose(tester, env);
    },
  );

  testWidgets('narrow phone keeps hour and minute pairs on one line', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env, size: const Size(360, 800));

    final Map<String, List<String>> digits = <String, List<String>>{
      'clock-local': <String>[
        twoDigits(env.controller.nowLocal.hour),
        twoDigits(env.controller.nowLocal.minute),
      ],
      'clock-utc': <String>[
        twoDigits(env.controller.nowUtc.hour),
        twoDigits(env.controller.nowUtc.minute),
      ],
    };
    for (final MapEntry<String, List<String>> entry in digits.entries) {
      final Finder card = find.byKey(ValueKey<String>(entry.key));
      for (final String pair in entry.value) {
        final Finder text = find.descendant(
          of: card,
          matching: find.text(pair),
        );
        expect(text, findsOneWidget);
        // A wrapped pair becomes about two lines tall (~124 px at 72 px
        // font size), while one line stays under 90 px.
        expect(
          tester.getSize(text).height,
          lessThan(90),
          reason: '${entry.key} digit pair $pair must stay on one line',
        );
      }
    }
    expect(tester.takeException(), isNull);

    await _dispose(tester, env);
  });

  testWidgets('theme uses a slim thumb for desktop scrollbars', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    final BuildContext context = tester.element(
      find.byKey(const ValueKey<String>('clock-local')),
    );
    final ScrollbarThemeData scrollbar = Theme.of(context).scrollbarTheme;
    expect(scrollbar.thickness!.resolve(<WidgetState>{}), 3);
    expect(scrollbar.thickness!.resolve(<WidgetState>{WidgetState.hovered}), 5);
    expect(scrollbar.thickness!.resolve(<WidgetState>{WidgetState.dragged}), 5);
    expect(scrollbar.trackVisibility!.resolve(<WidgetState>{}), isFalse);
    expect(scrollbar.radius, const Radius.circular(99));
    expect(scrollbar.crossAxisMargin, 2);
    expect(scrollbar.interactive, isTrue);

    await _dispose(tester, env);
  });

  testWidgets('detail overlay seconds keep ticking while it is open', (
    WidgetTester tester,
  ) async {
    DateTime current = DateTime(2026, 12, 19, 21, 41, 36);
    final _Env env = await _makeEnv(now: () => current);
    await _pumpOpenTime(tester, env);

    await tester.tap(find.byKey(const ValueKey<String>('clock-utc')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    Finder detailSeconds(String value) => find.descendant(
      of: find.byKey(const ValueKey<String>('detail-seconds')),
      matching: find.text(value),
    );
    expect(detailSeconds('36'), findsOneWidget);

    current = current.add(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(detailSeconds('37'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 240));
    await _dispose(tester, env);
  });

  testWidgets('clock ticker pauses while inactive and catches up on resume', (
    WidgetTester tester,
  ) async {
    DateTime current = DateTime(2026, 12, 19, 21, 41, 36);
    final _Env env = await _makeEnv(now: () => current);
    await _pumpOpenTime(tester, env);

    Finder localSeconds(String value) => find.descendant(
      of: find.byKey(const ValueKey<String>('seconds-local')),
      matching: find.text(value),
    );
    expect(localSeconds('36'), findsOneWidget);

    // ignore: invalid_use_of_protected_member
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    current = current.add(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      localSeconds('37'),
      findsNothing,
      reason: 'no clock rebuilds while the app is inactive',
    );

    // ignore: invalid_use_of_protected_member
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(localSeconds('37'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _dispose(tester, env);
  });

  testWidgets('calendar tab steps months, selects a day and returns to today', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    await tester.tap(find.byKey(const ValueKey<String>('mobile-nav-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(tester.takeException(), isNull);
    expect(find.text('农历 · 节气 · 节假日与宜忌'), findsOneWidget);
    expect(find.text('2026年12月'), findsOneWidget);
    expect(find.text('冬月 · 丙午马年'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('calendar-day-2026-12-19')),
      findsOneWidget,
    );
    expect(find.text('12月19日'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('calendar-next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('2027年1月'), findsOneWidget);
    expect(find.text('腊月 · 丙午马年'), findsOneWidget);
    expect(find.text('1月19日'), findsOneWidget);

    final Finder newYear = find.byKey(
      const ValueKey<String>('calendar-day-2027-1-1'),
    );
    expect(newYear, findsOneWidget);
    await tester.tap(newYear);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('1月1日'), findsOneWidget);
    expect(find.text('元旦节'), findsWidgets);
    expect(find.textContaining('宜'), findsWidgets);
    expect(find.textContaining('忌'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('calendar-today')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2026年12月'), findsOneWidget);
    expect(find.text('12月19日'), findsOneWidget);

    await _dispose(tester, env);
  });

  testWidgets('home clock cards expand into standard-time details', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);

    await tester.tap(find.byKey(const ValueKey<String>('clock-local')));
    await _pumpBriefly(tester);

    expect(find.text('时钟详情'), findsOneWidget);
    expect(find.text('CST · UTC+8 中国标准时间'), findsOneWidget);
    expect(find.text('Asia/Shanghai · UTC'), findsOneWidget);
    expect(find.textContaining('第 353 天'), findsOneWidget);
    expect(find.text('参考地区'), findsOneWidget);
    expect(
      find.text(standardForOffsetMinutes(480)!.regionLine),
      findsOneWidget,
    );
    expect(find.text('当前主时钟'), findsOneWidget);
    expect(find.text('息屏全屏会优先显示这一面时钟'), findsNothing);
    expect(find.textContaining('不会让电脑进入系统全屏'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('clock-set-primary-local')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    expect(find.text('CST · UTC+8 中国标准时间'), findsNothing);
    expect(find.byKey(const ValueKey<String>('clock-local')), findsOneWidget);

    // The overlay closes back to the home route, so the other clock is available.
    await tester.tap(find.byKey(const ValueKey<String>('clock-utc')));
    await _pumpBriefly(tester);
    expect(
      find.byKey(const ValueKey<String>('clock-set-primary-utc')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('clock-set-primary-local')),
      findsNothing,
    );
    expect(find.text('UTC · UTC+0 协调世界时'), findsOneWidget);
    expect(find.text('UTC · Etc/UTC'), findsOneWidget);
    expect(find.text('当前主时钟'), findsNothing);

    final Finder setUtc = find.byKey(
      const ValueKey<String>('clock-set-primary-utc'),
    );
    await tester.ensureVisible(setUtc);
    await tester.pump();
    await tester.tap(setUtc);
    await _pumpBriefly(tester);
    expect(env.controller.isUtcPrimary, isTrue);
    expect(find.text('当前主时钟'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    expect(find.text('时钟详情'), findsNothing);

    await _dispose(tester, env);
  });

  testWidgets('world page lists fixed standards and expands card details', (
    WidgetTester tester,
  ) async {
    final _Env env = await _makeEnv();
    await _pumpOpenTime(tester, env);
    await _tapNav(tester, 1);

    await tester.tap(find.byKey(const ValueKey<String>('filter-standard')));
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('standard-card--720')),
      findsOneWidget,
    );
    expect(find.textContaining('固定偏移 · 不实行夏令时'), findsWidgets);
    expect(find.text('UTC−12 国际日期变更线西部时间'), findsOneWidget);
    expect(
      find.text('AoE · UTC−12 国际日期变更线西部时间'),
      findsNothing,
      reason: 'standard-card headlines omit the abbreviation prefix',
    );

    await tester.tap(find.byKey(const ValueKey<String>('standard-card--720')));
    await _pumpBriefly(tester);
    expect(find.text('标准时间详情'), findsOneWidget);
    expect(find.text('UTC−12 国际日期变更线西部时间'), findsOneWidget);
    expect(find.text('标准代码'), findsOneWidget);
    expect(find.text('AoE'), findsWidgets);
    expect(find.text('代表地区'), findsOneWidget);
    expect(find.textContaining('不参与夏令时切换'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    expect(find.text('标准代码'), findsNothing);
    expect(find.text('标准时间详情'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('standard-card--720')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('world-search')),
      '中国标准时间',
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('standard-card-480')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('standard-card--720')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('standard-card-480')));
    await _pumpBriefly(tester);
    expect(find.text('UTC+8 中国标准时间'), findsOneWidget);
    expect(find.text('CST · UTC+8 中国标准时间'), findsNothing);
    expect(find.text('标准代码'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('world-search')),
      '不存在的时区',
    );
    await tester.pump();
    expect(find.text('没有找到匹配的标准时间'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('world-search')),
      '',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('filter-selected')));
    await _pumpBriefly(tester);
    final Finder london = find.byKey(
      const ValueKey<String>('world-card-london'),
    );
    expect(london, findsOneWidget);
    await tester.tap(london);
    await _pumpBriefly(tester);
    expect(find.text('Europe/London'), findsOneWidget);
    expect(find.text('时区标识'), findsOneWidget);
    expect(find.text('当前缩写'), findsOneWidget);
    expect(find.text('同偏移标准'), findsOneWidget);
    expect(find.text('伦敦'), findsOneWidget);
    expect(find.text('日出 / 日落'), findsOneWidget);
    expect(find.text('Europe/London · UTC'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('detail-close')).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('detail-close')));
    await _pumpBriefly(tester);
    expect(find.text('Europe/London'), findsNothing);
    expect(london, findsOneWidget);

    await _dispose(tester, env);
  });
}
