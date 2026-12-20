import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Accepts a host name or `host:port` and returns its normalised form, or null
/// when the address could not be a unicast NTP endpoint. The port defaults to
/// 123, matching the NTP client mode used below.
String? normalizeNtpServer(String input) {
  final String value = input.trim().toLowerCase();
  if (value.isEmpty ||
      RegExp(r'\s').hasMatch(value) ||
      value.contains('://') ||
      value.contains('/') ||
      value.contains('@')) {
    return null;
  }
  String host = value;
  int port = 123;
  final int firstColon = value.indexOf(':');
  if (firstColon >= 0) {
    if (firstColon != value.lastIndexOf(':')) return null;
    host = value.substring(0, firstColon);
    port = int.tryParse(value.substring(firstColon + 1)) ?? -1;
  }
  if (host.isEmpty || host.length > 253 || port < 1 || port > 65535) {
    return null;
  }
  final bool validHost = RegExp(r'^[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?$')
      .hasMatch(host);
  if (!validHost ||
      host.contains('..') ||
      host.startsWith('.') ||
      host.endsWith('.')) {
    return null;
  }
  return port == 123 ? host : '$host:$port';
}

/// 校时失败时抛出的可读异常。服务层只把它当作一次尝试失败，随后切换下一来源。
class TimeSyncException implements Exception {
  const TimeSyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 时间来源的可注入接口。单元测试不访问真实网络，直接实现该接口即可。
abstract interface class TimeProbe {
  Future<SyncReport> queryNtp(String server);

  Future<SyncReport> queryHttps();
}

/// 默认实现：UDP NTP + HTTPS 回退。
class SystemTimeProbe implements TimeProbe {
  SystemTimeProbe({
    http.Client? client,
    DateTime Function()? now,
    List<String>? httpsEndpoints,
  }) : _now = now ?? DateTime.now,
       _httpsProbe = HttpsTimeProbe(
         client: client,
         now: now,
         endpoints: httpsEndpoints,
       );

  final DateTime Function() _now;
  final HttpsTimeProbe _httpsProbe;

  @override
  Future<SyncReport> queryNtp(String server) =>
      NtpClient(now: _now).query(server);

  @override
  Future<SyncReport> queryHttps() => _httpsProbe.query();
}

/// 应用层使用的校时编排：先依次尝试 UDP NTP，全部失败才走 HTTPS。
class TimeSyncService {
  TimeSyncService({
    TimeProbe? probe,
    this.ntpServers = const <String>[
      'ntp.aliyun.com',
      'time.cloudflare.com',
      'time.apple.com',
    ],
    this.ntpTimeout = const Duration(seconds: 2),
  }) : probe = probe ?? SystemTimeProbe();

  final TimeProbe probe;
  final List<String> ntpServers;
  final Duration ntpTimeout;

  /// 返回第一次成功的结果；失败时返回可展示的提示，不抛异常。
  /// 失败不会产生 [SyncReport]，因此调用方可以保留上一次成功校准的数据。
  Future<SyncResult> calibrate({
    List<String> customNtpServers = const <String>[],
  }) async {
    final List<String> servers = <String>[];
    for (final String raw in <String>[...customNtpServers, ...ntpServers]) {
      final String? server = normalizeNtpServer(raw);
      if (server != null && !servers.contains(server)) {
        servers.add(server);
      }
    }
    for (final String server in servers) {
      try {
        final report = await probe
            .queryNtp(server)
            .timeout(ntpTimeout + const Duration(milliseconds: 500));
        return SyncResult.success(report);
      } on Object {
        // 当前 NTP 节点不可达/响应非法，继续下一节点。
      }
    }

    try {
      final report = await probe.queryHttps().timeout(
        const Duration(seconds: 24),
      );
      return SyncResult.success(report);
    } on Object {
      // 所有来源均失败；不再向前抛出网络细节。
    }

    return SyncResult.failure('无法连接校时服务，请检查网络后重试。');
  }
}

/// 一个 NTP v4 客户端，只请求发送时间（Client 模式），不修改本机时钟。
class NtpClient {
  NtpClient({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static const int _ntpEpochOffsetSeconds = 2208988800;

  Future<SyncReport> query(
    String server, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final String? normalized = normalizeNtpServer(server);
    if (normalized == null) {
      throw TimeSyncException('$server 地址无效');
    }
    final int colon = normalized.lastIndexOf(':');
    final String host = colon < 0 ? normalized : normalized.substring(0, colon);
    final int port = colon < 0
        ? 123
        : int.parse(normalized.substring(colon + 1));

    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    Timer? timer;

    try {
      final addresses = await InternetAddress.lookup(host).timeout(timeout);
      if (addresses.isEmpty) {
        throw TimeSyncException('$server 无法解析');
      }
      final address = addresses.firstWhere(
        (candidate) => candidate.type == InternetAddressType.IPv4,
        orElse: () => addresses.first,
      );
      final bindAddress = address.type == InternetAddressType.IPv6
          ? InternetAddress.anyIPv6
          : InternetAddress.anyIPv4;

      socket = await RawDatagramSocket.bind(bindAddress, 0);
      final completer = Completer<Uint8List>();
      subscription = socket.listen(
        (event) {
          if (event != RawSocketEvent.read) {
            return;
          }
          while (true) {
            final datagram = socket?.receive();
            if (datagram == null) {
              break;
            }
            final data = datagram.data;
            final validNtpReply =
                data.length >= 48 &&
                (data[0] & 0x07) == 4 &&
                data[1] != 0 &&
                data[1] < 16;
            if (validNtpReply && !completer.isCompleted) {
              completer.complete(Uint8List.fromList(data));
              break;
            }
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        },
      );
      timer = Timer(timeout, () {
        if (!completer.isCompleted) {
          completer.completeError(TimeoutException('NTP 响应超时', timeout));
        }
      });

      final request = Uint8List(48);
      // LI=0, VN=4, Mode=3 (Client).
      request[0] = 0x23;

      final t1 = _now().toUtc();
      final stopwatch = Stopwatch()..start();
      final sent = socket.send(request, address, port);
      if (sent == 0) {
        throw const TimeSyncException('NTP 请求发送失败');
      }

      final response = await completer.future;
      final t4 = _now().toUtc();
      stopwatch.stop();

      final t2 = ntpTimestampToUtc(response, 32);
      final t3 = ntpTimestampToUtc(response, 40);
      final earliestPlausible = DateTime.utc(2020);
      if (t2.isBefore(earliestPlausible) || t3.isBefore(earliestPlausible)) {
        throw const TimeSyncException('NTP 时间戳无效');
      }

      final offsetMicros =
          ((t2.difference(t1).inMicroseconds +
                      t3.difference(t4).inMicroseconds) /
                  2)
              .round();
      final serverProcessingMicros = t3.difference(t2).inMicroseconds;
      final rttMicros = (stopwatch.elapsedMicroseconds - serverProcessingMicros)
          .clamp(0, 60000000)
          .toInt();
      final offset = Duration(microseconds: offsetMicros);

      return SyncReport(
        source: TimeSource.ntp,
        server: normalized,
        offset: offset,
        roundTrip: Duration(microseconds: rttMicros),
        calibratedAtUtc: t4.add(offset),
        usedFallback: false,
      );
    } finally {
      timer?.cancel();
      await subscription?.cancel();
      socket?.close();
    }
  }

  /// NTP 时间戳为 1900 起的 32 位秒 + 32 位小数（UTC）。
  static DateTime ntpTimestampToUtc(Uint8List buffer, int offset) {
    if (buffer.length < offset + 8) {
      throw const TimeSyncException('NTP 响应长度不足');
    }
    final seconds =
        (buffer[offset] << 24) |
        (buffer[offset + 1] << 16) |
        (buffer[offset + 2] << 8) |
        buffer[offset + 3];
    final fraction =
        (buffer[offset + 4] << 24) |
        (buffer[offset + 5] << 16) |
        (buffer[offset + 6] << 8) |
        buffer[offset + 7];
    if (seconds == 0) {
      throw const TimeSyncException('NTP 时间戳缺失');
    }
    final unixSeconds = seconds - _ntpEpochOffsetSeconds;
    final micros = unixSeconds * 1000000 + (fraction * 1000000 ~/ 0x100000000);
    return DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true);
  }
}

/// 公共 HTTPS 时间接口。只用标准 HTTPS 证书，不依赖任何私有密钥。
/// 作为 NTP 全部失败后的备用来源，精度受接口自身的时间戳粒度限制。
class HttpsTimeProbe {
  HttpsTimeProbe({
    http.Client? client,
    DateTime Function()? now,
    List<String>? endpoints,
    this.timeout = const Duration(seconds: 6),
  }) : _client = client ?? http.Client(),
       _now = now ?? DateTime.now,
       _endpoints = endpoints ?? defaultEndpoints;

  static const List<String> defaultEndpoints = <String>[
    'https://cloudflare.com/cdn-cgi/trace',
    'https://timeapi.io/api/time/current/zone?timeZone=UTC',
  ];

  final http.Client _client;
  final DateTime Function() _now;
  final List<String> _endpoints;
  final Duration timeout;

  Future<SyncReport> query() async {
    for (final endpoint in _endpoints) {
      try {
        final headerResponse = await _get(endpoint);
        if (headerResponse.statusCode != 200) {
          throw TimeSyncException('HTTP ${headerResponse.statusCode}');
        }

        // 第一条请求用于建立连接并复用 keep-alive；第二条的往返耗时更接近
        // 纯网络 RTT，用它来取服务器时间戳的中点。
        final stopwatch = Stopwatch()..start();
        final t1 = _now().toUtc();
        final response = await _get(endpoint);
        final t4 = _now().toUtc();
        stopwatch.stop();

        if (response.statusCode != 200) {
          throw TimeSyncException('HTTP ${response.statusCode}');
        }
        final stamp = _parseServerTime(endpoint, response);
        final serverUtc = stamp.utc.add(stamp.roundingCompensation);
        final midpoint = t1.add(
          Duration(microseconds: stopwatch.elapsedMicroseconds ~/ 2),
        );
        final offset = serverUtc.difference(midpoint);
        final uri = Uri.parse(endpoint);

        return SyncReport(
          source: TimeSource.https,
          server: uri.host,
          offset: offset,
          roundTrip: stopwatch.elapsed,
          calibratedAtUtc: t4.add(offset),
          usedFallback: true,
        );
      } on Object {
        // 换下一个 HTTPS 节点。
      }
    }
    throw const TimeSyncException('HTTPS 校时源均不可用');
  }

  Future<http.Response> _get(String endpoint) {
    return _client
        .get(
          Uri.parse(endpoint),
          headers: const <String, String>{
            'Accept': 'application/json, text/plain, */*',
            'Cache-Control': 'no-cache',
            'User-Agent': 'OpenTime/1.0',
          },
        )
        .timeout(timeout);
  }

  _ServerStamp _parseServerTime(String endpoint, http.Response response) {
    final host = Uri.parse(endpoint).host;
    if (host.contains('cloudflare.com')) {
      final match = RegExp(
        r'^ts=([0-9]+(?:\.[0-9]+)?)\s*$',
        multiLine: true,
      ).firstMatch(response.body);
      if (match == null) {
        throw const TimeSyncException('Cloudflare 响应缺少 ts');
      }
      final epochSeconds = double.parse(match.group(1)!);
      final wholeSeconds = epochSeconds.floor();
      final fractionMicros = ((epochSeconds - wholeSeconds) * 1e6).round();
      final hasOnlyWholeSeconds = fractionMicros == 0;
      final utc = DateTime.fromMillisecondsSinceEpoch(
        wholeSeconds * 1000,
        isUtc: true,
      ).add(Duration(microseconds: fractionMicros));
      // Cloudflare 的 ts 只有整秒。取这一秒区间的中点，把最大误差从 1 秒减半。
      return _ServerStamp(
        utc: utc,
        roundingCompensation: hasOnlyWholeSeconds
            ? const Duration(milliseconds: 500)
            : Duration.zero,
      );
    }

    Object? body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      throw const TimeSyncException('HTTPS 时间响应不是合法 JSON');
    }
    if (body is! Map<String, dynamic>) {
      throw const TimeSyncException('HTTPS 时间响应格式无法识别');
    }

    final isTimeApi = host.contains('timeapi.io');
    if (isTimeApi) {
      final raw = body['dateTime'];
      if (raw is! String) {
        throw const TimeSyncException('timeapi.io 响应缺少 dateTime');
      }
      return _ServerStamp(
        utc: _parseUtcWallClock(raw),
        roundingCompensation: Duration.zero,
      );
    }

    // worldtimeapi 等兼容格式：优先 utc_datetime，再退到 datetime。
    for (final key in const <String>['utc_datetime', 'datetime']) {
      final raw = body[key];
      if (raw is String) {
        return _ServerStamp(
          utc: DateTime.parse(raw).toUtc(),
          roundingCompensation: Duration.zero,
        );
      }
    }
    final unixtime = body['unixtime'];
    if (unixtime is num) {
      return _ServerStamp(
        utc: DateTime.fromMillisecondsSinceEpoch(
          unixtime.round() * 1000,
          isUtc: true,
        ),
        roundingCompensation: const Duration(milliseconds: 500),
      );
    }
    throw const TimeSyncException('HTTPS 时间响应缺少时间戳');
  }

  /// timeapi.io 的 dateTime 是“UTC 墙钟时间”，没有 Z 后缀，且小数位可多于 6 位。
  DateTime _parseUtcWallClock(String raw) {
    final match = RegExp(r'^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(?:\.(\d+))?$')
        .firstMatch(raw.trim());
    if (match == null) {
      return DateTime.parse(raw).toUtc();
    }
    final seconds = DateTime.parse('${match.group(1)}Z');
    final fraction = match.group(2);
    if (fraction == null) {
      return seconds;
    }
    final normalized = fraction.padRight(6, '0').substring(0, 6);
    return seconds.add(Duration(microseconds: int.parse(normalized)));
  }
}

class _ServerStamp {
  const _ServerStamp({required this.utc, required this.roundingCompensation});

  final DateTime utc;
  final Duration roundingCompensation;
}
