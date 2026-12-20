import 'dart:math' as math;

/// Sunrise / sunset computed with the compact NOAA solar equations.
/// Times are real instants (UTC); `polarDay` and `polarNight` cover places
/// where the sun does not cross the horizon that day.
class SolarWindow {
  final DateTime? sunriseUtc;
  final DateTime? sunsetUtc;
  final bool polarDay;
  final bool polarNight;

  const SolarWindow({
    this.sunriseUtc,
    this.sunsetUtc,
    this.polarDay = false,
    this.polarNight = false,
  });

  bool get hasHorizonCrossing =>
      sunriseUtc != null && sunsetUtc != null && !polarDay && !polarNight;

  bool isDaylightAt(DateTime instant) {
    if (polarDay) return true;
    if (polarNight) return false;
    if (!hasHorizonCrossing) return false;
    final DateTime utc = instant.toUtc();
    return !utc.isBefore(sunriseUtc!) && utc.isBefore(sunsetUtc!);
  }
}

/// [localDate] only supplies the calendar day in the city's own timezone.
SolarWindow solarWindowForLocalDate({
  required DateTime localDate,
  required double latitude,
  required double longitude,
}) {
  final int year = localDate.year;
  final DateTime januaryFirst = DateTime.utc(year, 1, 1);
  final DateTime day = DateTime.utc(year, localDate.month, localDate.day);
  final int dayOfYear = day.difference(januaryFirst).inDays + 1;
  final double gamma = 2 * math.pi / 365.0 * (dayOfYear - 1);

  final double equationOfTime =
      229.18 *
      (0.000075 +
          0.001868 * math.cos(gamma) -
          0.032077 * math.sin(gamma) -
          0.014615 * math.cos(2 * gamma) -
          0.040849 * math.sin(2 * gamma));

  final double declination =
      0.006918 -
      0.399912 * math.cos(gamma) +
      0.070257 * math.sin(gamma) -
      0.006758 * math.cos(2 * gamma) +
      0.000907 * math.sin(2 * gamma) -
      0.002697 * math.cos(3 * gamma) +
      0.00148 * math.sin(3 * gamma);

  final double latRad = latitude * math.pi / 180.0;
  final double zenithRad = 90.833 * math.pi / 180.0;
  final double cosHourAngle =
      math.cos(zenithRad) / (math.cos(latRad) * math.cos(declination)) -
      math.tan(latRad) * math.tan(declination);

  if (cosHourAngle > 1.0) {
    return const SolarWindow(polarNight: true);
  }
  if (cosHourAngle < -1.0) {
    return const SolarWindow(polarDay: true);
  }

  final double hourAngleRad = math.acos(cosHourAngle);
  final double hourAngleDegrees = hourAngleRad * 180.0 / math.pi;
  final double sunriseMinutes =
      720.0 - 4.0 * (longitude + hourAngleDegrees) - equationOfTime;
  final double sunsetMinutes =
      720.0 - 4.0 * (longitude - hourAngleDegrees) - equationOfTime;
  final DateTime base = DateTime.utc(year, localDate.month, localDate.day);

  DateTime atMinutes(double minutes) =>
      base.add(Duration(microseconds: (minutes * 60.0 * 1000000.0).round()));

  return SolarWindow(
    sunriseUtc: atMinutes(sunriseMinutes),
    sunsetUtc: atMinutes(sunsetMinutes),
  );
}

/// Minutes after local midnight for an instant displayed at [utcOffset].
/// The result is clamped to 0..1439 for the progress rail and can be null for
/// a polar day/night where there is no horizon crossing to draw.
int? localSunriseMinute(SolarWindow window, Duration utcOffset) {
  if (!window.hasHorizonCrossing) return null;
  final DateTime shifted = window.sunriseUtc!.add(utcOffset);
  return shifted.hour * 60 + shifted.minute;
}

int? localSunsetMinute(SolarWindow window, Duration utcOffset) {
  if (!window.hasHorizonCrossing) return null;
  final DateTime shifted = window.sunsetUtc!.add(utcOffset);
  return shifted.hour * 60 + shifted.minute;
}
