import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opentime/core/calendar_info.dart';
import 'package:opentime/core/cities.dart';
import 'package:opentime/core/formatting.dart';
import 'package:opentime/core/models.dart';
import 'package:opentime/core/solar.dart';
import 'package:opentime/core/time_standards.dart';
import 'package:opentime/core/time_sync.dart';
import 'package:opentime/core/weather_service.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

SyncReport _report(TimeSource source, String server) => SyncReport(
  source: source,
  server: server,
  offset: const Duration(milliseconds: 125),
  roundTrip: const Duration(milliseconds: 18),
  calibratedAtUtc: DateTime.utc(2026, 12, 19, 13, 41, 36, 125),
  usedFallback: source == TimeSource.https,
);

class _ScriptedProbe implements TimeProbe {
  _ScriptedProbe({this.failNtp = false, this.failHttps = false});

  final bool failNtp;
  final bool failHttps;
  final List<String> ntpAttempts = <String>[];
  int httpsCalls = 0;

  @override
  Future<SyncReport> queryNtp(String server) async {
    ntpAttempts.add(server);
    if (failNtp) throw const TimeSyncException('ntp offline');
    return _report(TimeSource.ntp, server);
  }

  @override
  Future<SyncReport> queryHttps() async {
    httpsCalls++;
    if (failHttps) throw const TimeSyncException('https offline');
    return _report(TimeSource.https, 'timeapi.io');
  }
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('formatting', () {
    test('clock, date and offset helpers', () {
      final DateTime t = DateTime(2026, 12, 19, 9, 5, 7);
      expect(formatHhmm(t), '09:05');
      expect(formatHhmmss(t), '09:05:07');
      expect(dateWeekZh(DateTime(2026, 12, 19)), '12月19日 周六');
      expect(
        formatUtcOffset(const Duration(hours: 5, minutes: 30)),
        'UTC+5:30',
      );
      expect(formatUtcOffset(const Duration(hours: -5)), 'UTC−5');
      expect(clockDifference(const Duration(minutes: 90)), '比本地快 1 小时 30 分钟');
      expect(clockDifference(const Duration(hours: -5)), '比本地慢 5 小时');
      expect(
        relativeDayLabel(
          DateTime(2026, 12, 20, 0, 41),
          DateTime(2026, 12, 19, 21, 41),
        ),
        '次日',
      );
      expect(
        relativeDayLabel(
          DateTime(2026, 12, 18, 23, 10),
          DateTime(2026, 12, 19, 9, 10),
        ),
        '前一日',
      );
      expect(formatLatency(const Duration(milliseconds: 32)), '32 ms');
      expect(
        formatSignedSeconds(const Duration(milliseconds: 125)),
        '+0.125 秒',
      );
      expect(
        formatSignedSeconds(const Duration(milliseconds: -125)),
        '−0.125 秒',
      );
      expect(weatherWmoLabel(0), '晴');
      expect(weatherWmoLabel(61), '雨');
      expect(temperatureText(8.2), '8°');
    });
  });

  group('cities and local calendars', () {
    test('city table ids are unique and timezone-backed', () {
      expect(kCities.length, greaterThanOrEqualTo(50));
      expect(kCityById.keys.toSet().length, kCities.length);
      for (final City city in kCities) {
        expect(tz.getLocation(city.tzId).name, city.tzId);
      }
      final DateTime localNow = DateTime(2026, 12, 19, 12);
      final City? local = localRepresentativeCity(localNow);
      expect(local, isNotNull);
      expect(
        tz.TZDateTime.from(
          localNow.toUtc(),
          tz.getLocation(local!.tzId),
        ).timeZoneOffset,
        localNow.timeZoneOffset,
      );
    });

    test('calendar for 2026-12-19 matches Concept C sample data', () {
      final CalendarInfo info = calendarInfoFor(DateTime(2026, 12, 19));
      expect(info.lunarMonthDay, '冬月十一');
      expect(info.dayOfYear, 353);
      expect(info.daysInYear, 365);
      expect(info.daysToNewYear, 13);
      expect(info.nextFestivalName, '元旦');
      expect(info.daysToNextFestival, 13);
      expect(info.nextFestivalDate.year, 2027);
      expect(info.nextFestivalDate.month, 1);
      expect(info.nextFestivalDate.day, 1);
    });

    test('calendar recognises an actual festival day', () {
      final CalendarInfo info = calendarInfoFor(DateTime(2027, 1, 1));
      expect(info.todayFestivalName, isNotNull);
      expect(info.nextFestivalName, isNotEmpty);
      expect(info.daysToNextFestival, 0);
    });
  });

  group('solar window', () {
    const double shanghaiLat = 31.2304;
    const double shanghaiLon = 121.4737;

    test('Shanghai has daylight at local noon in December', () {
      final SolarWindow window = solarWindowForLocalDate(
        localDate: DateTime(2026, 12, 19),
        latitude: shanghaiLat,
        longitude: shanghaiLon,
      );
      expect(window.hasHorizonCrossing, isTrue);
      expect(window.isDaylightAt(DateTime.utc(2026, 12, 19, 4)), isTrue);
      expect(window.isDaylightAt(DateTime.utc(2026, 12, 18, 20)), isFalse);
      final int? sunrise = localSunriseMinute(window, const Duration(hours: 8));
      final int? sunset = localSunsetMinute(window, const Duration(hours: 8));
      expect(sunrise, isNotNull);
      expect(sunset, greaterThan(sunrise!));
      expect(sunrise, inInclusiveRange(360, 420));
    });

    test('polar night and polar day are represented explicitly', () {
      final SolarWindow winter = solarWindowForLocalDate(
        localDate: DateTime(2026, 12, 19),
        latitude: 78.22,
        longitude: 15.65,
      );
      expect(winter.polarNight, isTrue);
      expect(winter.hasHorizonCrossing, isFalse);
      expect(winter.isDaylightAt(DateTime.utc(2026, 12, 19, 12)), isFalse);

      final SolarWindow summer = solarWindowForLocalDate(
        localDate: DateTime(2026, 6, 21),
        latitude: 78.22,
        longitude: 15.65,
      );
      expect(summer.polarDay, isTrue);
      expect(summer.isDaylightAt(DateTime.utc(2026, 6, 21, 0)), isTrue);
    });
  });

  group('time synchronization', () {
    test('NTP timestamp decodes seconds and binary fraction', () {
      final DateTime whole = DateTime.utc(2026, 12, 19, 13, 41, 36);
      final int seconds = (whole.millisecondsSinceEpoch ~/ 1000) + 2208988800;
      final Uint8List buffer = Uint8List(48);
      final ByteData data = ByteData.sublistView(buffer);
      data.setUint32(32, seconds, Endian.big);
      data.setUint32(36, 0x80000000, Endian.big);
      expect(
        NtpClient.ntpTimestampToUtc(buffer, 32),
        whole.add(const Duration(milliseconds: 500)),
      );
      expect(
        () => NtpClient.ntpTimestampToUtc(Uint8List(48), 32),
        throwsA(isA<TimeSyncException>()),
      );
    });

    test('first reachable NTP server wins and no HTTPS call is made', () async {
      final _ScriptedProbe probe = _ScriptedProbe();
      final TimeSyncService service = TimeSyncService(probe: probe);
      final SyncResult result = await service.calibrate();
      expect(result.isSuccess, isTrue);
      expect(result.report!.source, TimeSource.ntp);
      expect(probe.ntpAttempts, <String>['ntp.aliyun.com']);
      expect(probe.httpsCalls, 0);
    });

    test('custom NTP addresses are normalised and validated', () {
      expect(normalizeNtpServer(' Time.Example.com '), 'time.example.com');
      expect(normalizeNtpServer('time.example.com:123'), 'time.example.com');
      expect(
        normalizeNtpServer('time.example.com:1234'),
        'time.example.com:1234',
      );
      expect(normalizeNtpServer('https://time.example.com'), isNull);
      expect(normalizeNtpServer('time.example.com:0'), isNull);
      expect(normalizeNtpServer('time.example.com:70000'), isNull);
      expect(normalizeNtpServer('not a host'), isNull);
      expect(normalizeNtpServer('ntp.example.com/path'), isNull);
      expect(normalizeNtpServer(''), isNull);
    });

    test(
      'custom NTP servers are tried first and deduplicated against built-ins',
      () async {
        final _ScriptedProbe probe = _ScriptedProbe(failNtp: true);
        final TimeSyncService service = TimeSyncService(probe: probe);
        final SyncResult result = await service.calibrate(
          customNtpServers: const <String>[
            ' Time.Example.com ',
            'time.example.com:123',
            'ntp.aliyun.com',
          ],
        );
        expect(result.report!.source, TimeSource.https);
        expect(probe.ntpAttempts, <String>[
          'time.example.com',
          'ntp.aliyun.com',
          'time.cloudflare.com',
          'time.apple.com',
        ]);
      },
    );

    test(
      'all NTP failures fall back to HTTPS and report the fallback',
      () async {
        final _ScriptedProbe probe = _ScriptedProbe(failNtp: true);
        final TimeSyncService service = TimeSyncService(probe: probe);
        final SyncResult result = await service.calibrate();
        expect(result.isSuccess, isTrue);
        expect(result.report!.source, TimeSource.https);
        expect(result.report!.usedFallback, isTrue);
        expect(probe.ntpAttempts.length, 3);
        expect(probe.httpsCalls, 1);
      },
    );

    test(
      'all sources failing returns a readable error without throwing',
      () async {
        final _ScriptedProbe probe = _ScriptedProbe(
          failNtp: true,
          failHttps: true,
        );
        final TimeSyncService service = TimeSyncService(probe: probe);
        final SyncResult result = await service.calibrate();
        expect(result.isSuccess, isFalse);
        expect(result.report, isNull);
        expect(result.error, contains('无法连接校时服务'));
      },
    );

    test(
      'Cloudflare trace ts is parsed with midpoint rounding compensation',
      () async {
        final DateTime fixed = DateTime.utc(2026, 12, 19, 13, 41, 36);
        final int seconds = fixed.millisecondsSinceEpoch ~/ 1000;
        int requests = 0;
        final MockClient client = MockClient((http.Request request) async {
          requests++;
          return http.Response(
            'fl=1\nh=cloudflare.com\nts=$seconds.000\nloc=CN\n',
            200,
          );
        });
        final HttpsTimeProbe probe = HttpsTimeProbe(
          client: client,
          now: () => fixed,
          endpoints: const <String>['https://cloudflare.com/cdn-cgi/trace'],
        );
        final SyncReport report = await probe.query();
        expect(
          requests,
          2,
          reason: 'one warm-up request, then one measured request',
        );
        expect(report.source, TimeSource.https);
        expect(report.server, 'cloudflare.com');
        expect(report.offset.inMilliseconds, inInclusiveRange(495, 500));
        expect(report.usedFallback, isTrue);
      },
    );

    test(
      'timeapi dateTime with seven fractional digits is treated as UTC',
      () async {
        final DateTime fixed = DateTime.utc(2026, 12, 19, 13, 41, 36);
        final MockClient client = MockClient((http.Request request) async {
          return http.Response(
            jsonEncode(<String, Object>{
              'year': 2026,
              'month': 12,
              'day': 19,
              'hour': 13,
              'minute': 41,
              'seconds': 36,
              'milliSeconds': 123,
              'dateTime': '2026-12-19T13:41:36.1234567',
              'timeZone': 'UTC',
            }),
            200,
          );
        });
        final HttpsTimeProbe probe = HttpsTimeProbe(
          client: client,
          now: () => fixed,
          endpoints: const <String>[
            'https://timeapi.io/api/time/current/zone?timeZone=UTC',
          ],
        );
        final SyncReport report = await probe.query();
        expect(report.server, 'timeapi.io');
        expect(report.offset.inMilliseconds, inInclusiveRange(115, 124));
      },
    );

    test(
      'an unavailable first HTTPS source falls through to the next',
      () async {
        final DateTime fixed = DateTime.utc(2026, 12, 19, 13, 41, 36);
        final MockClient client = MockClient((http.Request request) async {
          if (request.url.host.contains('cloudflare')) {
            return http.Response('upstream unavailable', 503);
          }
          return http.Response(
            '{"dateTime":"2026-12-19T13:41:36.5000000","timeZone":"UTC"}',
            200,
          );
        });
        final HttpsTimeProbe probe = HttpsTimeProbe(
          client: client,
          now: () => fixed,
          endpoints: HttpsTimeProbe.defaultEndpoints,
        );
        final SyncReport report = await probe.query();
        expect(report.server, 'timeapi.io');
        expect(report.offset.inMilliseconds, inInclusiveRange(490, 500));
      },
    );
  });

  group('weather parsing', () {
    test('Open-Meteo payload maps to a WeatherSnapshot', () async {
      final MockClient client = MockClient((http.Request request) async {
        expect(request.url.host, 'api.open-meteo.com');
        expect(request.url.queryParameters['latitude'], '31.2304');
        return http.Response(
          jsonEncode(<String, Object>{
            'current': <String, Object>{
              'temperature_2m': 8.1,
              'apparent_temperature': 6.0,
              'weather_code': 0,
            },
            'daily': <String, Object>{
              'temperature_2m_max': <num>[10.0],
              'temperature_2m_min': <num>[2.0],
            },
          }),
          200,
        );
      });
      final WeatherService service = WeatherService(client: client);
      final WeatherSnapshot snapshot = await service.fetchForCity(
        cityById('shanghai'),
      );
      expect(snapshot.cityName, '上海');
      expect(snapshot.temperatureC, 8.1);
      expect(snapshot.feelsLikeC, 6.0);
      expect(snapshot.highC, 10.0);
      expect(snapshot.lowC, 2.0);
      expect(snapshot.weatherCode, 0);
    });

    test('HTTP errors become a readable WeatherException', () async {
      final MockClient client = MockClient(
        (http.Request request) async => http.Response('bad gateway', 502),
      );
      final WeatherService service = WeatherService(client: client);
      await expectLater(
        service.fetchAt(cityName: '上海', latitude: 31.2304, longitude: 121.4737),
        throwsA(isA<WeatherException>()),
      );
    });
  });

  group('time standards', () {
    test('38 fixed offsets cover UTC−12 through UTC+14', () {
      expect(kTimeStandards.length, 38);
      final Set<int> offsets = kTimeStandards
          .map((TimeStandard standard) => standard.offsetMinutes)
          .toSet();
      expect(offsets.length, 38);
      expect(offsets.reduce((int a, int b) => a < b ? a : b), -720);
      expect(offsets.reduce((int a, int b) => a > b ? a : b), 840);
      expect(
        offsets,
        containsAll(<int>[
          -720,
          -660,
          -600,
          -570,
          -540,
          -480,
          -420,
          -360,
          -300,
          -240,
          -210,
          -180,
          -120,
          -60,
          0,
          60,
          120,
          180,
          210,
          240,
          270,
          300,
          330,
          345,
          360,
          390,
          420,
          480,
          525,
          540,
          570,
          600,
          630,
          660,
          720,
          765,
          780,
          840,
        ]),
      );

      final TimeStandard cst = standardForOffsetMinutes(480)!;
      expect(cst.abbreviation, 'CST');
      expect(cst.offsetLabel, 'UTC+8');
      expect(cst.nameZh, '中国标准时间');
      expect(cst.label, 'CST · UTC+8 中国标准时间');
      expect(standardForOffsetMinutes(481), isNull);

      for (final TimeStandard standard in kTimeStandards) {
        expect(standard.label, contains('UTC'));
        expect(standard.nameZh, isNotEmpty);
        expect(standard.nameEn, isNotEmpty);
        expect(standard.regions, isNotEmpty);
      }
    });

    test('search accepts ASCII/Unicode minus, offsets and abbreviations', () {
      List<int> matches(String query) => kTimeStandards
          .where((TimeStandard standard) => standard.matches(query))
          .map((TimeStandard standard) => standard.offsetMinutes)
          .toList();

      expect(matches('utc-5'), <int>[-300]);
      expect(matches('UTC−5'), <int>[-300]);
      expect(matches('UTC − 5'), <int>[-300]);
      expect(matches('中国标准时间'), <int>[480]);
      // "ACST" (Australian Central Standard Time) also contains "cst".
      expect(matches('cst'), <int>[-360, 480, 570]);
      expect(matches('utc+8'), containsAll(<int>[480, 525]));
      expect(matches('npt'), <int>[345]);
    });
  });
}
