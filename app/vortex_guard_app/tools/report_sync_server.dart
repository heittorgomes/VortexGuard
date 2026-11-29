import 'dart:convert';
import 'dart:io';
import 'dart:math';

Future<void> main(List<String> arguments) async {
  final port = _integerOption(arguments, '--port') ?? 8787;
  final token =
      _stringOption(arguments, '--token') ??
      Platform.environment['VORTEXGUARD_SYNC_TOKEN'];
  if (token == null || token.trim().length < 16) {
    stderr.writeln(
      'Use --token com pelo menos 16 caracteres ou '
      'VORTEXGUARD_SYNC_TOKEN.',
    );
    exitCode = 64;
    return;
  }

  final storage = File(
    _stringOption(arguments, '--storage') ?? 'vortexguard_reports.json',
  );
  final reports = await _loadReports(storage);
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('VortexGuard sync server ativo em http://0.0.0.0:$port');

  await for (final request in server) {
    try {
      await _handleRequest(request, reports, storage, token.trim());
    } catch (error, stackTrace) {
      stderr.writeln('Falha ao processar requisição: $error');
      stderr.writeln(stackTrace);
      request.response
        ..statusCode = HttpStatus.internalServerError
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'error': 'erro interno'}));
      await request.response.close();
    }
  }
}

Future<void> _handleRequest(
  HttpRequest request,
  Map<String, Map<String, dynamic>> reports,
  File storage,
  String token,
) async {
  if (request.method != 'POST' || request.uri.path != '/v1/reports/sync') {
    request.response
      ..statusCode = HttpStatus.notFound
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({'error': 'rota não encontrada'}));
    await request.response.close();
    return;
  }
  if (!_authorized(request, token)) {
    request.response
      ..statusCode = HttpStatus.unauthorized
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({'error': 'token inválido'}));
    await request.response.close();
    return;
  }

  final body = await utf8.decoder.bind(request).join();
  final payload = jsonDecode(body);
  if (payload is! Map<String, dynamic> || payload['reports'] is! List) {
    throw const FormatException('payload de relatos inválido');
  }
  final incoming = (payload['reports'] as List)
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .where(_validReport)
      .toList();
  for (final report in incoming) {
    reports[report['id'] as String] = report;
  }
  await _saveReports(storage, reports);

  final nearby = _nearbyReports(incoming, reports.values);
  request.response
    ..statusCode = HttpStatus.ok
    ..headers.contentType = ContentType.json
    ..write(
      jsonEncode({
        'uploaded': incoming.length,
        'reports': nearby,
        'message': 'Relatos sincronizados com filtro aproximado de 50 km',
      }),
    );
  await request.response.close();
}

bool _authorized(HttpRequest request, String token) {
  final header = request.headers.value(HttpHeaders.authorizationHeader);
  return header == 'Bearer $token';
}

bool _validReport(Map<String, dynamic> report) {
  final id = report['id'];
  final timestamp = report['timestamp'];
  return id is String &&
      id.isNotEmpty &&
      timestamp is String &&
      DateTime.tryParse(timestamp) != null &&
      report['type'] is String;
}

List<Map<String, dynamic>> _nearbyReports(
  List<Map<String, dynamic>> incoming,
  Iterable<Map<String, dynamic>> all,
) {
  final origins = incoming
      .map(_coordinates)
      .whereType<(double, double)>()
      .toList(growable: false);
  if (origins.isEmpty) return incoming;
  return all.where((report) {
    final point = _coordinates(report);
    return point != null &&
        origins.any((origin) => _distanceKm(origin, point) <= 50);
  }).toList();
}

(double, double)? _coordinates(Map<String, dynamic> report) {
  final latitude = (report['latitude'] as num?)?.toDouble();
  final longitude = (report['longitude'] as num?)?.toDouble();
  if (latitude == null ||
      longitude == null ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180) {
    return null;
  }
  return (latitude, longitude);
}

double _distanceKm((double, double) left, (double, double) right) {
  const radius = 6371.0;
  final dLat = _radians(right.$1 - left.$1);
  final dLon = _radians(right.$2 - left.$2);
  final a =
      sin(dLat / 2) * sin(dLat / 2) +
      cos(_radians(left.$1)) *
          cos(_radians(right.$1)) *
          sin(dLon / 2) *
          sin(dLon / 2);
  return radius * 2 * atan2(sqrt(a), sqrt(1 - a));
}

double _radians(double degrees) => degrees * pi / 180;

Future<Map<String, Map<String, dynamic>>> _loadReports(File storage) async {
  if (!await storage.exists()) return {};
  final decoded = jsonDecode(await storage.readAsString());
  if (decoded is! List) return {};
  return {
    for (final item in decoded.whereType<Map>())
      if (_validReport(Map<String, dynamic>.from(item)))
        (item['id'] as String): Map<String, dynamic>.from(item),
  };
}

Future<void> _saveReports(
  File storage,
  Map<String, Map<String, dynamic>> reports,
) async {
  await storage.writeAsString(jsonEncode(reports.values.toList()));
}

String? _stringOption(List<String> arguments, String name) {
  final index = arguments.indexOf(name);
  return index >= 0 && index + 1 < arguments.length
      ? arguments[index + 1]
      : null;
}

int? _integerOption(List<String> arguments, String name) {
  final value = _stringOption(arguments, name);
  return value == null ? null : int.tryParse(value);
}
