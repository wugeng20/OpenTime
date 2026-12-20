import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class LocationException implements Exception {
  final String message;
  const LocationException(this.message);

  @override
  String toString() => message;
}

/// Supplies a weather position. It is intentionally separate from the clock:
/// a missing permission or a VPN exit node must never change the device clock
/// or the time zone used by the local card.
abstract interface class WeatherLocationProvider {
  Future<WeatherLocation> current();
  void close();
}

/// Tries the device's location first, then a clearly-labelled IP estimate.
class DeviceWeatherLocationProvider implements WeatherLocationProvider {
  DeviceWeatherLocationProvider({
    http.Client? client,
    Duration timeout = const Duration(seconds: 8),
    Future<Position?> Function()? readDevicePosition,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       // Kept as public option names; the fields stay private to the provider.
       // ignore: prefer_initializing_formals
       _timeout = timeout,
       // ignore: prefer_initializing_formals
       _readDevicePosition = readDevicePosition;

  final http.Client _client;
  final bool _ownsClient;
  final Duration _timeout;
  final Future<Position?> Function()? _readDevicePosition;

  static const String _userAgent = 'OpenTime/2.0 (Flutter; weather location)';

  @override
  Future<WeatherLocation> current() async {
    final WeatherLocation? device = await _deviceLocation();
    if (device != null) return device;

    final WeatherLocation? approximate = await _ipLocation();
    if (approximate != null) return approximate;

    throw const LocationException('无法获取当前位置，IP 近似定位也暂时不可用。');
  }

  Future<WeatherLocation?> _deviceLocation() async {
    try {
      final Position? position = await (_readDevicePosition ?? _gpsPosition)()
          .timeout(_timeout);
      if (position == null) return null;
      final String label =
          await _reverseName(position.latitude, position.longitude) ?? '当前位置';
      return WeatherLocation(
        label: label,
        latitude: position.latitude,
        longitude: position.longitude,
        kind: WeatherLocationKind.device,
      );
    } on Object {
      // Missing permission, a disabled service and a desktop without a sensor
      // all have the same graceful fallback here. The UI never claims GPS then.
      return null;
    }
  }

  Future<Position?> _gpsPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever ||
        permission == LocationPermission.unableToDetermine) {
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        // Low accuracy is plenty for weather and less likely to wait for a fix.
        timeLimit: Duration(seconds: 8),
      ),
    );
  }

  Future<String?> _reverseName(double latitude, double longitude) async {
    try {
      final Uri uri = Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        <String, String>{
          'latitude': latitude.toStringAsFixed(5),
          'longitude': longitude.toStringAsFixed(5),
          'localityLanguage': 'zh',
        },
      );
      final http.Response response = await _client
          .get(uri, headers: const <String, String>{'User-Agent': _userAgent})
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      for (final String key in <String>[
        'city',
        'locality',
        'principalSubdivision',
        'countryName',
      ]) {
        final String value = '${decoded[key] ?? ''}'.trim();
        if (value.isNotEmpty) return value;
      }
    } on Object {
      // The coordinate is still valid without a friendly place name.
    }
    return null;
  }

  Future<WeatherLocation?> _ipLocation() async {
    final WeatherLocation? named = await _fromIpWho();
    if (named != null) return named;
    return _fromIpInfo();
  }

  Future<WeatherLocation?> _fromIpWho() async {
    try {
      final http.Response response = await _client
          .get(
            Uri.parse('https://ipwho.is/?lang=zh-CN'),
            headers: const <String, String>{'User-Agent': _userAgent},
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['success'] == false) return null;
      final num? latitude = decoded['latitude'] as num?;
      final num? longitude = decoded['longitude'] as num?;
      if (latitude == null || longitude == null) return null;
      final String label =
          <String>[
                '${decoded['city'] ?? ''}',
                '${decoded['region'] ?? ''}',
                '${decoded['country'] ?? ''}',
              ]
              .map((String value) => value.trim())
              .firstWhere(
                (String value) => value.isNotEmpty,
                orElse: () => 'IP 近似定位',
              );
      return WeatherLocation(
        label: label,
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
        kind: WeatherLocationKind.approximate,
      );
    } on Object {
      return null;
    }
  }

  Future<WeatherLocation?> _fromIpInfo() async {
    try {
      final http.Response response = await _client
          .get(
            Uri.parse('https://ipinfo.io/json'),
            headers: const <String, String>{'User-Agent': _userAgent},
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final List<String> parts = '${decoded['loc'] ?? ''}'.split(',');
      if (parts.length != 2) return null;
      final double? latitude = double.tryParse(parts[0]);
      final double? longitude = double.tryParse(parts[1]);
      if (latitude == null || longitude == null) return null;
      final String label =
          <String>[
                '${decoded['city'] ?? ''}',
                '${decoded['region'] ?? ''}',
                '${decoded['country'] ?? ''}',
              ]
              .map((String value) => value.trim())
              .firstWhere(
                (String value) => value.isNotEmpty,
                orElse: () => 'IP 近似定位',
              );
      return WeatherLocation(
        label: label,
        latitude: latitude,
        longitude: longitude,
        kind: WeatherLocationKind.approximate,
      );
    } on Object {
      return null;
    }
  }

  @override
  void close() {
    if (_ownsClient) _client.close();
  }
}
