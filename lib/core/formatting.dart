String twoDigits(int value) => value.toString().padLeft(2, '0');

String formatHhmm(DateTime time) =>
    '${twoDigits(time.hour)}:${twoDigits(time.minute)}';

String formatHhmmss(DateTime time) =>
    '${twoDigits(time.hour)}:${twoDigits(time.minute)}:${twoDigits(time.second)}';

String formatHms(DateTime time) =>
    '${twoDigits(time.hour)}:${twoDigits(time.minute)}:${twoDigits(time.second)}';

String formatMinutesSeconds(Duration duration) {
  final int total = duration.inSeconds;
  final int minutes = total ~/ 60;
  final int seconds = total % 60;
  if (minutes >= 60) {
    return '${minutes ~/ 60} 小时 ${minutes % 60} 分';
  }
  return '$minutes 分 ${twoDigits(seconds)} 秒';
}

const List<String> _weekdays = <String>['一', '二', '三', '四', '五', '六', '日'];

String weekdayZh(DateTime time) => '周${_weekdays[time.weekday - 1]}';

String monthDayZh(DateTime time) => '${time.month}月${time.day}日';

String dateWeekZh(DateTime time) => '${monthDayZh(time)} ${weekdayZh(time)}';

String formatUtcOffset(Duration offset) {
  final int minutes = offset.inMinutes;
  final String sign = minutes < 0 ? '−' : '+';
  final int absolute = minutes.abs();
  final int hours = absolute ~/ 60;
  final int mins = absolute % 60;
  if (mins == 0) return 'UTC$sign$hours';
  return 'UTC$sign$hours:${twoDigits(mins)}';
}

String formatOffsetDelta(Duration offset) {
  final int minutes = offset.inMinutes;
  if (minutes == 0) return '±0 分';
  final String sign = minutes < 0 ? '−' : '+';
  final int absolute = minutes.abs();
  if (absolute < 60) return '$sign$absolute 分';
  final int hours = absolute ~/ 60;
  final int mins = absolute % 60;
  return mins == 0 ? '$sign$hours 小时' : '$sign$hours 小时 $mins 分';
}

/// Difference between a city's clock and this device's clock.
String clockDifference(Duration delta) {
  final int minutes = delta.inMinutes;
  if (minutes == 0) return '与本地相同';
  final int absolute = minutes.abs();
  final int hours = absolute ~/ 60;
  final int mins = absolute % 60;
  final String amount = <String>[
    if (hours > 0) '$hours 小时',
    if (mins > 0) '$mins 分钟',
  ].join(' ');
  return minutes > 0 ? '比本地快 $amount' : '比本地慢 $amount';
}

/// "次日" / "前一日" when a foreign clock is on another calendar day.
String? relativeDayLabel(DateTime cityTime, DateTime localTime) {
  final DateTime a = DateTime.utc(cityTime.year, cityTime.month, cityTime.day);
  final DateTime b = DateTime.utc(
    localTime.year,
    localTime.month,
    localTime.day,
  );
  final int difference = a.difference(b).inDays;
  if (difference == 1) return '次日';
  if (difference == -1) return '前一日';
  if (difference == 0) return null;
  return difference > 0 ? '晚 $difference 天' : '早 ${difference.abs()} 天';
}

String formatSignedSeconds(Duration offset) {
  final double seconds = offset.inMicroseconds / 1000000.0;
  final String sign = seconds > 0 ? '+' : (seconds < 0 ? '−' : '±');
  return '$sign${seconds.abs().toStringAsFixed(3)} 秒';
}

String formatLatency(Duration duration) {
  final double ms = duration.inMicroseconds / 1000.0;
  if (ms < 1000) return '${ms.round()} ms';
  return '${(ms / 1000).toStringAsFixed(2)} s';
}

String weatherWmoLabel(int code) {
  if (code == 0) return '晴';
  if (code == 1) return '大致晴朗';
  if (code == 2) return '多云';
  if (code == 3) return '阴';
  if (code == 45 || code == 48) return '雾';
  if (code >= 51 && code <= 57) return '毛毛雨';
  if (code >= 61 && code <= 67) return '雨';
  if (code >= 71 && code <= 77) return '雪';
  if (code >= 80 && code <= 82) return '阵雨';
  if (code >= 85 && code <= 86) return '阵雪';
  if (code >= 95) return '雷雨';
  return '多云';
}

bool weatherIsWet(int code) => code >= 51;

String temperatureText(double value) => '${value.round()}°';
