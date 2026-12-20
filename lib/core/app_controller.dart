import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'cities.dart';
import 'location_service.dart';
import 'models.dart';
import 'platform_bridge.dart';
import 'time_sync.dart';
import 'weather_service.dart';

enum ClockChoice { local, utc }

/// Application state: calibrated clock, preferred cities, weather and saved
/// display settings. The operating system clock is never modified.
class AppController extends ChangeNotifier {
  AppController({
    required SharedPreferences preferences,
    TimeSyncService? timeSyncService,
    WeatherService? weatherService,
    WeatherLocationProvider? locationProvider,
    PlatformBridge? platformBridge,
    DateTime Function()? now,
  }) : _prefs = preferences,
       _timeSync = timeSyncService ?? TimeSyncService(),
       _weatherService = weatherService ?? WeatherService(),
       _locationProvider = locationProvider ?? DeviceWeatherLocationProvider(),
       _bridge = platformBridge ?? PlatformBridge(),
       _now = now ?? DateTime.now {
    _loadPreferences();
    _localCity =
        localRepresentativeCity(_now().toLocal()) ?? cityById('shanghai');
  }

  static const List<String> defaultCityIds = <String>[
    'london',
    'newYork',
    'tokyo',
    'sydney',
  ];

  static const Duration weatherFreshFor = Duration(minutes: 30);

  final SharedPreferences _prefs;
  final TimeSyncService _timeSync;
  final WeatherService _weatherService;
  final WeatherLocationProvider _locationProvider;
  final PlatformBridge _bridge;
  final DateTime Function() _now;

  late City _localCity;

  // Defaults match concept C.
  ClockChoice _homeClock = ClockChoice.local;
  List<String> _selectedCityIds = List<String>.of(defaultCityIds);
  bool _alwaysOn = true;
  bool _autoCalibrateOnStart = true;
  // OpenTime deliberately opens in its clean light theme on first launch.
  // "Follow system" is available, but it is an explicit choice.
  AppearanceMode _appearance = AppearanceMode.light;
  List<String> _customNtpServers = <String>[];
  SyncReport? _report;
  bool _syncing = false;
  String? _syncError;
  WeatherSnapshot? _weather;
  bool _weatherLoading = false;
  String? _weatherError;
  Timer? _weatherRetryTimer;
  bool _fullscreen = false;

  void _loadPreferences() {
    final String? choice = _prefs.getString('homeClock');
    if (choice == ClockChoice.utc.name) {
      _homeClock = ClockChoice.utc;
    }
    final List<String>? stored = _prefs.getStringList('selectedCityIds');
    if (stored != null) {
      _selectedCityIds = stored
          .where((String id) => kCityById.containsKey(id))
          .toList(growable: true);
    }
    _alwaysOn = _prefs.getBool('alwaysOn') ?? true;
    _autoCalibrateOnStart = _prefs.getBool('autoCalibrateOnStart') ?? true;
    final String? savedAppearance = _prefs.getString('appearance');
    _appearance = AppearanceMode.values.firstWhere(
      (AppearanceMode mode) => mode.name == savedAppearance,
      orElse: () => AppearanceMode.light,
    );
    _customNtpServers = <String>[
      for (final String raw
          in _prefs.getStringList('customNtpServers') ?? const <String>[])
        if (normalizeNtpServer(raw) != null) normalizeNtpServer(raw)!,
    ];

    final String? savedReport = _prefs.getString('syncReport');
    if (savedReport != null) {
      try {
        final Object? decoded = jsonDecode(savedReport);
        if (decoded is Map<String, dynamic>) {
          _report = SyncReport.fromJson(decoded);
        }
      } on Object {
        _report = null;
      }
    }

    // v2 includes the location source. The old v1 cache was tied to a
    // hard-coded home city, so it is intentionally ignored.
    final String? savedWeather = _prefs.getString('weatherSnapshotV2');
    if (savedWeather != null) {
      try {
        final Object? decoded = jsonDecode(savedWeather);
        if (decoded is Map<String, dynamic>) {
          _weather = WeatherSnapshot.fromJson(decoded);
        }
      } on Object {
        _weather = null;
      }
    }
  }

  /// Starts optional background refresh. Called once from the app root.
  void startBackgroundTasks() {
    unawaited(_bridge.setKeepAwake(_fullscreen || _alwaysOn));
    if (_autoCalibrateOnStart) {
      unawaited(calibrate(silent: true));
    }
    unawaited(_refreshWeatherOnStart());
  }

  Future<void> _refreshWeatherOnStart() async {
    await refreshWeather();
    if (_weather == null && _weatherError != null) {
      // On a fresh desktop install the first location + network round trip can
      // land before permissions or connectivity have settled. Retry once
      // quietly instead of leaving the user on an error card.
      _weatherRetryTimer?.cancel();
      _weatherRetryTimer = Timer(const Duration(seconds: 3), () {
        _weatherRetryTimer = null;
        unawaited(refreshWeather(force: true));
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Clock
  // ---------------------------------------------------------------------------

  DateTime get nowUtc => _now().toUtc().add(_report?.offset ?? Duration.zero);

  DateTime get nowLocal => nowUtc.toLocal();

  Duration get localUtcOffset => nowLocal.timeZoneOffset;

  City get localCity => _localCity;

  /// The most trustworthy place label available: the located weather place
  /// when there is one, otherwise the device-zone representative city.
  String get localPlaceName {
    final String? weatherPlace = _weather?.cityName;
    if (weatherPlace != null && weatherPlace.trim().isNotEmpty) {
      return weatherPlace;
    }
    return _localCity.nameZh;
  }

  bool get isUtcPrimary => _homeClock == ClockChoice.utc;

  ClockChoice get homeClock => _homeClock;

  SyncReport? get report => _report;

  bool get isCalibrated => _report != null;

  bool get syncing => _syncing;

  String? get syncError => _syncError;

  bool get alwaysOn => _alwaysOn;

  bool get autoCalibrateOnStart => _autoCalibrateOnStart;

  AppearanceMode get appearance => _appearance;

  /// Custom servers are tried before the three built-in ones.
  List<String> get customNtpServers =>
      List<String>.unmodifiable(_customNtpServers);

  List<String> get ntpServers => <String>[
    ..._customNtpServers,
    ..._timeSync.ntpServers,
  ];

  bool get isFullscreen => _fullscreen;

  void setHomeClock(ClockChoice choice) {
    if (_homeClock == choice) return;
    _homeClock = choice;
    unawaited(_prefs.setString('homeClock', choice.name));
    notifyListeners();
  }

  void toggleHomeClock() {
    setHomeClock(
      _homeClock == ClockChoice.local ? ClockChoice.utc : ClockChoice.local,
    );
  }

  /// NTP first, HTTPS as fallback. Returns true only if a fresh report arrived.
  Future<bool> calibrate({bool silent = false}) async {
    if (_syncing) return false;
    _syncing = true;
    _syncError = null;
    notifyListeners();

    final SyncResult result = await _timeSync.calibrate(
      customNtpServers: _customNtpServers,
    );
    _syncing = false;
    final SyncReport? report = result.report;
    if (report != null) {
      _report = report;
      _syncError = null;
      try {
        await _prefs.setString('syncReport', jsonEncode(report.toJson()));
      } on Object {
        // A cache write failure must not discard a good calibration.
      }
    } else {
      _syncError = result.error ?? '校时失败，请稍后重试。';
    }
    notifyListeners();
    return report != null;
  }

  // ---------------------------------------------------------------------------
  // World clock
  // ---------------------------------------------------------------------------

  List<City> get selectedCities => <City>[
    for (final String id in _selectedCityIds)
      if (kCityById[id] != null) kCityById[id]!,
  ];

  bool isCitySelected(String id) => _selectedCityIds.contains(id);

  void toggleCity(String id) {
    if (!kCityById.containsKey(id)) return;
    if (_selectedCityIds.contains(id)) {
      _selectedCityIds.remove(id);
    } else {
      _selectedCityIds.add(id);
    }
    unawaited(_prefs.setStringList('selectedCityIds', _selectedCityIds));
    notifyListeners();
  }

  void restoreDefaultCities() {
    _selectedCityIds = List<String>.of(defaultCityIds);
    unawaited(_prefs.setStringList('selectedCityIds', _selectedCityIds));
    notifyListeners();
  }

  tz.Location locationFor(City city) => tz.getLocation(city.tzId);

  /// Wall-clock reading in a city, for the current calibrated instant.
  DateTime cityNow(City city) => tz.TZDateTime.from(nowUtc, locationFor(city));

  Duration cityUtcOffset(City city) =>
      locationFor(city).timeZone(nowUtc.millisecondsSinceEpoch).offset;

  bool cityIsDst(City city) =>
      locationFor(city).timeZone(nowUtc.millisecondsSinceEpoch).isDst;

  /// Whether this zone changes offset at any point in the current local year.
  /// Used to decide whether "冬令时" is meaningful outside DST.
  bool cityUsesDst(City city) {
    final tz.Location location = locationFor(city);
    final int localYear = tz.TZDateTime.from(nowUtc, location).year;
    final int january = DateTime.utc(localYear, 1, 1).millisecondsSinceEpoch;
    final int july = DateTime.utc(localYear, 7, 1).millisecondsSinceEpoch;
    return location.timeZone(january).offset != location.timeZone(july).offset;
  }

  /// The standard (winter) offset for a city's local calendar year. For
  /// southern-hemisphere zones the smaller of the January/July offsets is the
  /// standard one; zones without DST simply return their fixed offset.
  Duration cityStandardOffset(City city) {
    final tz.Location location = locationFor(city);
    final int localYear = tz.TZDateTime.from(nowUtc, location).year;
    final int january = DateTime.utc(localYear, 1, 1).millisecondsSinceEpoch;
    final int july = DateTime.utc(localYear, 7, 1).millisecondsSinceEpoch;
    final Duration first = location.timeZone(january).offset;
    final Duration second = location.timeZone(july).offset;
    return first <= second ? first : second;
  }

  /// "UTC+0 · 冬令时" or "UTC+9" — the secondary line under a city name.
  String cityZoneLine(City city, {bool includeCountry = false}) {
    final List<String> parts = <String>[
      if (includeCountry) city.countryZh,
      _offsetText(cityUtcOffset(city)),
    ];
    if (cityIsDst(city)) {
      parts.add('夏令时');
    } else if (cityUsesDst(city)) {
      parts.add('冬令时');
    }
    return parts.join(' · ');
  }

  String get localZoneLine {
    final String offset = _offsetText(localUtcOffset);
    final String name = nowLocal.timeZoneName;
    if (name.isEmpty || name.toUpperCase() == offset.toUpperCase()) {
      return offset;
    }
    return '$offset · $name';
  }

  String _offsetText(Duration offset) {
    final int minutes = offset.inMinutes;
    final String sign = minutes < 0 ? '−' : '+';
    final int absolute = minutes.abs();
    final int hours = absolute ~/ 60;
    final int remainder = absolute % 60;
    if (remainder == 0) return 'UTC$sign$hours';
    return 'UTC$sign$hours:${remainder.toString().padLeft(2, '0')}';
  }

  // ---------------------------------------------------------------------------
  // Weather
  // ---------------------------------------------------------------------------

  WeatherSnapshot? get weather => _weather;

  bool get weatherLoading => _weatherLoading;

  String? get weatherError => _weatherError;

  Future<void> refreshWeather({bool force = false}) async {
    if (_weatherLoading) return;
    _weatherRetryTimer?.cancel();
    _weatherRetryTimer = null;
    final WeatherSnapshot? cached = _weather;
    final bool fresh =
        cached != null &&
        _now().toUtc().difference(cached.fetchedAtUtc) < weatherFreshFor;
    if (!force && fresh) return;

    _weatherLoading = true;
    _weatherError = null;
    notifyListeners();
    try {
      final WeatherLocation location = await _locationProvider.current();
      final WeatherSnapshot snapshot = (await _weatherService.fetchAt(
        cityName: location.label,
        latitude: location.latitude,
        longitude: location.longitude,
      )).withLocationSource(location.kind);
      _weather = snapshot;
      _weatherError = null;
      try {
        await _prefs.setString(
          'weatherSnapshotV2',
          jsonEncode(snapshot.toJson()),
        );
      } on Object {
        // Cache is optional.
      }
    } on LocationException catch (error) {
      _weatherError = error.message;
    } on WeatherException catch (error) {
      _weatherError = error.message;
    } on Object {
      _weatherError = '天气更新失败，请稍后重试。';
    } finally {
      _weatherLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Settings + full screen
  // ---------------------------------------------------------------------------

  void setAlwaysOn(bool value) {
    if (_alwaysOn == value) return;
    _alwaysOn = value;
    unawaited(_prefs.setBool('alwaysOn', value));
    unawaited(_bridge.setKeepAwake(_fullscreen || _alwaysOn));
    notifyListeners();
  }

  void setAutoCalibrateOnStart(bool value) {
    if (_autoCalibrateOnStart == value) return;
    _autoCalibrateOnStart = value;
    unawaited(_prefs.setBool('autoCalibrateOnStart', value));
    notifyListeners();
  }

  void setAppearance(AppearanceMode value) {
    if (_appearance == value) return;
    _appearance = value;
    unawaited(_prefs.setString('appearance', value.name));
    notifyListeners();
  }

  /// Returns a user-facing error, or null after the server was added.
  String? addCustomNtpServer(String input) {
    final String? normalized = normalizeNtpServer(input);
    if (normalized == null) {
      return '请输入主机名或主机名:端口，例如 time.example.com 或 ntp.example.com:123。';
    }
    if (_customNtpServers.contains(normalized) ||
        _timeSync.ntpServers.any(
          (String server) => normalizeNtpServer(server) == normalized,
        )) {
      return '这个 NTP 服务器已经在列表中了。';
    }
    _customNtpServers = <String>[..._customNtpServers, normalized];
    unawaited(_prefs.setStringList('customNtpServers', _customNtpServers));
    notifyListeners();
    return null;
  }

  void removeCustomNtpServer(String server) {
    if (!_customNtpServers.contains(server)) return;
    _customNtpServers = <String>[
      for (final String value in _customNtpServers)
        if (value != server) value,
    ];
    unawaited(_prefs.setStringList('customNtpServers', _customNtpServers));
    notifyListeners();
  }

  Future<void> enterFullscreen() async {
    if (_fullscreen) return;
    _fullscreen = true;
    await _bridge.setFullscreen(true);
    await _bridge.setKeepAwake(true);
  }

  Future<void> exitFullscreen() async {
    if (!_fullscreen) return;
    _fullscreen = false;
    await _bridge.setFullscreen(false);
    await _bridge.setKeepAwake(_alwaysOn);
  }

  /// Keeps the native title bar in step with the resolved app theme.
  Future<void> syncWindowAppearance({required bool dark}) async {
    await _bridge.setWindowAppearance(dark: dark);
  }

  @override
  void dispose() {
    _weatherRetryTimer?.cancel();
    _locationProvider.close();
    super.dispose();
  }
}
