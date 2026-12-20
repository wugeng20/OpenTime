/// Data shared by the clock services and the interface.
enum TimeSource { ntp, https }

extension TimeSourceLabel on TimeSource {
  String get label => this == TimeSource.ntp ? 'NTP' : 'HTTPS';
}

/// User-facing light preference. [system] follows the operating system.
enum AppearanceMode { system, light, dark }

extension AppearanceModeLabel on AppearanceMode {
  String get label => switch (this) {
    AppearanceMode.system => '跟随系统',
    AppearanceMode.light => '浅色',
    AppearanceMode.dark => '深色',
  };
}

/// A city that OpenTime knows how to put on a clock.
class City {
  final String id;
  final String nameZh;
  final String nameEn;
  final String countryZh;
  final String tzId;
  final double latitude;
  final double longitude;

  const City({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.countryZh,
    required this.tzId,
    required this.latitude,
    required this.longitude,
  });
}

/// A successful clock measurement. [offset] is how much must be added to the
/// device clock to get the reference time.
class SyncReport {
  final TimeSource source;
  final String server;
  final Duration offset;
  final Duration roundTrip;
  final DateTime calibratedAtUtc;
  final bool usedFallback;

  const SyncReport({
    required this.source,
    required this.server,
    required this.offset,
    required this.roundTrip,
    required this.calibratedAtUtc,
    required this.usedFallback,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'source': source.name,
    'server': server,
    'offsetMs': offset.inMicroseconds / 1000.0,
    'rttMs': roundTrip.inMicroseconds / 1000.0,
    'calibratedAtUtc': calibratedAtUtc.toIso8601String(),
    'usedFallback': usedFallback,
  };

  factory SyncReport.fromJson(Map<String, dynamic> json) {
    final sourceName = json['source'] as String? ?? TimeSource.https.name;
    return SyncReport(
      source: sourceName == TimeSource.ntp.name
          ? TimeSource.ntp
          : TimeSource.https,
      server: json['server'] as String? ?? '',
      offset: Duration(
        microseconds:
            ((json['offsetMs'] as num?) ?? 0).toDouble().round() * 1000,
      ),
      roundTrip: Duration(
        microseconds: ((json['rttMs'] as num?) ?? 0).toDouble().round() * 1000,
      ),
      calibratedAtUtc:
          DateTime.tryParse(json['calibratedAtUtc'] as String? ?? '')
              ?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      usedFallback: json['usedFallback'] as bool? ?? false,
    );
  }
}

/// Result of one calibration attempt. A failure never erases a previous good
/// report in the controller.
class SyncResult {
  final SyncReport? report;
  final String? error;

  const SyncResult.success(this.report) : error = null;
  const SyncResult.failure(this.error) : report = null;

  bool get isSuccess => report != null;
}

/// How the coordinates behind the weather were obtained. The interface makes
/// this visible instead of presenting an approximate IP position as GPS.
enum WeatherLocationKind { device, approximate }

extension WeatherLocationLabel on WeatherLocationKind {
  String get label => this == WeatherLocationKind.device ? '设备定位' : 'IP 近似定位';
}

/// The result of locating the user for the weather card. This is deliberately
/// only a weather input: the local clock always follows the device time zone.
class WeatherLocation {
  final String label;
  final double latitude;
  final double longitude;
  final WeatherLocationKind kind;

  const WeatherLocation({
    required this.label,
    required this.latitude,
    required this.longitude,
    required this.kind,
  });
}

/// A small, cachable weather reading. Open-Meteo does not require an API key.
class WeatherSnapshot {
  final String cityName;
  final double latitude;
  final double longitude;
  final double temperatureC;
  final double feelsLikeC;
  final double highC;
  final double lowC;
  final int weatherCode;
  final DateTime fetchedAtUtc;
  final WeatherLocationKind locationSource;

  const WeatherSnapshot({
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.temperatureC,
    required this.feelsLikeC,
    required this.highC,
    required this.lowC,
    required this.weatherCode,
    required this.fetchedAtUtc,
    this.locationSource = WeatherLocationKind.approximate,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'cityName': cityName,
    'latitude': latitude,
    'longitude': longitude,
    'temperatureC': temperatureC,
    'feelsLikeC': feelsLikeC,
    'highC': highC,
    'lowC': lowC,
    'weatherCode': weatherCode,
    'fetchedAtUtc': fetchedAtUtc.toIso8601String(),
    'locationSource': locationSource.name,
  };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) {
    double number(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return WeatherSnapshot(
      cityName: json['cityName'] as String? ?? '',
      latitude: number('latitude'),
      longitude: number('longitude'),
      temperatureC: number('temperatureC'),
      feelsLikeC: number('feelsLikeC'),
      highC: number('highC'),
      lowC: number('lowC'),
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      fetchedAtUtc:
          DateTime.tryParse(json['fetchedAtUtc'] as String? ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      locationSource: json['locationSource'] == WeatherLocationKind.device.name
          ? WeatherLocationKind.device
          : WeatherLocationKind.approximate,
    );
  }

  WeatherSnapshot withLocationSource(WeatherLocationKind source) {
    return WeatherSnapshot(
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
      temperatureC: temperatureC,
      feelsLikeC: feelsLikeC,
      highC: highC,
      lowC: lowC,
      weatherCode: weatherCode,
      fetchedAtUtc: fetchedAtUtc,
      locationSource: source,
    );
  }
}
