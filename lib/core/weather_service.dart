import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// 天气拉取失败时的可读异常；控制器会把旧缓存继续留在界面上。
class WeatherException implements Exception {
  const WeatherException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Open-Meteo 的免密钥天气接口。只拉取当前天气与当天最高/最低温。
class WeatherService {
  WeatherService({
    http.Client? client,
    this.timeout = const Duration(seconds: 9),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<WeatherSnapshot> fetchForCity(City city) {
    return fetchAt(
      cityName: city.nameZh,
      latitude: city.latitude,
      longitude: city.longitude,
    );
  }

  Future<WeatherSnapshot> fetchAt({
    required String cityName,
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      <String, String>{
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current': 'temperature_2m,apparent_temperature,weather_code',
        'daily': 'temperature_2m_max,temperature_2m_min,weather_code',
        'timezone': 'auto',
        'forecast_days': '1',
      },
    );

    http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on Object {
      throw const WeatherException('天气服务暂时无法连接');
    }
    if (response.statusCode != 200) {
      throw WeatherException('天气服务返回 ${response.statusCode}');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const WeatherException('天气数据格式无法识别');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const WeatherException('天气数据格式无法识别');
    }
    if (decoded['error'] == true) {
      throw WeatherException(decoded['reason'] as String? ?? '天气服务不可用');
    }

    final current = decoded['current'];
    final daily = decoded['daily'];
    if (current is! Map<String, dynamic> || daily is! Map<String, dynamic>) {
      throw const WeatherException('天气数据缺少当前天气');
    }

    double currentValue(String key) {
      final value = current[key];
      if (value is! num) {
        throw const WeatherException('天气数据不完整');
      }
      return value.toDouble();
    }

    double firstDaily(String key) {
      final value = daily[key];
      if (value is! List || value.isEmpty || value.first is! num) {
        throw const WeatherException('天气数据缺少当日高低温');
      }
      return (value.first as num).toDouble();
    }

    final weatherCode = current['weather_code'];
    if (weatherCode is! num) {
      throw const WeatherException('天气数据缺少天气代码');
    }

    return WeatherSnapshot(
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
      temperatureC: currentValue('temperature_2m'),
      feelsLikeC: currentValue('apparent_temperature'),
      highC: firstDaily('temperature_2m_max'),
      lowC: firstDaily('temperature_2m_min'),
      weatherCode: weatherCode.round(),
      fetchedAtUtc: DateTime.now().toUtc(),
    );
  }
}
