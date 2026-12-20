import 'app_controller.dart';
import 'formatting.dart';
import 'models.dart';
import 'solar.dart';

/// Everything the home preview and world list need for one city at this tick.
class CityReading {
  const CityReading({
    required this.city,
    required this.time,
    required this.utcOffset,
    required this.localOffset,
    required this.zoneLine,
    required this.abbreviation,
    required this.isDst,
    required this.usesDst,
    required this.solar,
    required this.isDaylight,
    required this.relativeDay,
    required this.workLabel,
    required this.sunriseMinute,
    required this.sunsetMinute,
    required this.progress,
  });

  final City city;
  final DateTime time;
  final Duration utcOffset;
  final Duration localOffset;

  /// "UTC+0 · 冬令时", "UTC+9", "UTC+10 · 夏令时" …
  final String zoneLine;
  final String abbreviation;
  final bool isDst;
  final bool usesDst;
  final SolarWindow solar;
  final bool isDaylight;
  final String? relativeDay;
  final String workLabel;
  final int? sunriseMinute;
  final int? sunsetMinute;

  /// 0..1 position of the current instant in the city's 24-hour local day.
  final double progress;

  int get clockDifferenceMinutes => utcOffset.inMinutes - localOffset.inMinutes;

  String get differenceText =>
      clockDifference(Duration(minutes: clockDifferenceMinutes));

  String get daylightLabel {
    if (solar.polarDay) return '极昼';
    if (solar.polarNight) return '极夜';
    return isDaylight ? '白昼' : '夜间';
  }

  /// Compact label used in the world list: country · (次日) · offset · DST.
  String get worldSubtitle {
    final List<String> parts = <String>[
      city.countryZh,
      ?relativeDay,
      formatUtcOffset(utcOffset),
      if (relativeDay == null)
        if (isDst) '夏令时' else if (usesDst) '冬令时',
    ];
    return parts.join(' · ');
  }
}

String workStatusForHour(int hour) {
  if (hour == 8) return '即将上班';
  if (hour >= 9 && hour < 18) return '工作时段';
  if (hour == 18) return '刚下班';
  return '休息时间';
}

CityReading readCity(AppController controller, City city) {
  final DateTime utc = controller.nowUtc;
  final Duration offset = controller.cityUtcOffset(city);
  final DateTime localDeviceTime = controller.nowLocal;
  final DateTime time = controller.cityNow(city);
  final SolarWindow window = solarWindowForLocalDate(
    localDate: time,
    latitude: city.latitude,
    longitude: city.longitude,
  );
  final bool isDst = controller.cityIsDst(city);
  final bool usesDst = controller.cityUsesDst(city);
  final String zoneLine = <String>[
    formatUtcOffset(offset),
    if (isDst) '夏令时' else if (usesDst) '冬令时',
  ].join(' · ');
  final int minute = time.hour * 60 + time.minute;
  return CityReading(
    city: city,
    time: time,
    utcOffset: offset,
    localOffset: localDeviceTime.timeZoneOffset,
    zoneLine: zoneLine,
    abbreviation: controller
        .locationFor(city)
        .timeZone(utc.millisecondsSinceEpoch)
        .abbreviation,
    isDst: isDst,
    usesDst: usesDst,
    solar: window,
    isDaylight: window.isDaylightAt(utc),
    relativeDay: relativeDayLabel(time, localDeviceTime),
    workLabel: workStatusForHour(time.hour),
    sunriseMinute: localSunriseMinute(window, offset),
    sunsetMinute: localSunsetMinute(window, offset),
    progress: ((minute * 60 + time.second) / 86400.0).clamp(0.0, 1.0),
  );
}
