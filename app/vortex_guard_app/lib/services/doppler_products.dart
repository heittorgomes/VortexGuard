import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// O que uma fonte permite afirmar. A ordem nao e uma escala de probabilidade.
enum EvidenceTier {
  /// Sem leitura utilizavel. Nunca significa ausencia de risco.
  unavailable('SEM LEITURA DE ROTAÇÃO'),

  /// Leitura atual e valida, sem assinatura na area coberta.
  noSignature('NADA INDICADO NESTA LEITURA'),

  /// Ambiente propicio segundo orgao oficial; nada foi medido girando.
  favorableConditions('CONDIÇÕES FAVORÁVEIS'),

  /// Algoritmo de radar ou meteorologista apontou rotacao; sem confirmacao.
  radarRotation('ROTAÇÃO INDICADA PELO RADAR'),

  /// Orgao oficial declarou o tornado como observado.
  confirmedTornado('TORNADO CONFIRMADO POR ÓRGÃO OFICIAL');

  const EvidenceTier(this.label);
  final String label;
}

/// Produto recebido, mas com conteudo que este leitor nao reconhece.
class UnreadableProduct implements Exception {
  const UnreadableProduct(this.reason);
  final String reason;
  @override
  String toString() => 'Produto não reconhecido: $reason';
}

class RotationSignature {
  const RotationSignature({
    required this.kind,
    required this.stormId,
    required this.azimuthDeg,
    required this.rangeNm,
    required this.latitude,
    required this.longitude,
    this.lowLevelDeltaKt,
    this.strengthRank,
  });

  /// `TVS`, `ETVS` ou `MESO`.
  final String kind;
  final String stormId;
  final int azimuthDeg;
  final int rangeNm;
  final double latitude;
  final double longitude;
  final int? lowLevelDeltaKt;
  final int? strengthRank;
}

class NexradRotationProduct {
  const NexradRotationProduct({
    required this.code,
    required this.radarLatitude,
    required this.radarLongitude,
    required this.volumeTime,
    required this.signatures,
  });

  static const tvsCode = 61;
  static const mesocycloneCode = 141;

  final int code;
  final double radarLatitude;
  final double radarLongitude;

  /// Inicio da varredura (UTC), nao a hora do download.
  final DateTime volumeTime;
  final List<RotationSignature> signatures;
}

/// Le os produtos NEXRAD Nivel III 61 (TVS) e 141 (mesociclone).
///
/// Estrutura conforme o ICD 2620001 do Radar Operations Center (NOAA). O
/// conteudo tabular e conferido: se a contagem declarada nao bate com as
/// linhas lidas, o produto e recusado em vez de virar "nenhuma rotacao".
NexradRotationProduct parseNexradRotation(Uint8List bytes) {
  final start = _messageStart(bytes);
  final data = ByteData.sublistView(bytes, start);
  if (data.lengthInBytes < 120) throw const UnreadableProduct('incompleto');
  final code = data.getInt16(0);
  final declaredLength = data.getInt32(8);
  if (data.getInt16(18) != -1 || data.getInt16(30) != code) {
    throw const UnreadableProduct('cabeçalho');
  }
  if (declaredLength > data.lengthInBytes) {
    throw const UnreadableProduct('truncado');
  }
  final latitude = data.getInt32(20) / 1000;
  final longitude = data.getInt32(24) / 1000;
  if (latitude.abs() > 90 || longitude.abs() > 180) {
    throw const UnreadableProduct('posição do radar');
  }
  final volumeTime = DateTime.utc(1970).add(
    Duration(days: data.getUint16(40) - 1, seconds: data.getInt32(42)),
  );
  final text = latin1.decode(Uint8List.sublistView(bytes, start));

  RotationSignature signature(
    RegExpMatch row, {
    required String kind,
    required String storm,
    required int azimuth,
    required int range,
    int? delta,
    int? rank,
  }) {
    final az = int.parse(row.group(azimuth)!);
    final nm = int.parse(row.group(range)!);
    if (az > 360 || nm > 250) throw const UnreadableProduct('azimute/distância');
    final (lat, lon) = projectFrom(latitude, longitude, az.toDouble(), nm * 1.852);
    return RotationSignature(
      kind: kind,
      stormId: storm,
      azimuthDeg: az,
      rangeNm: nm,
      latitude: lat,
      longitude: lon,
      lowLevelDeltaKt: delta,
      strengthRank: rank,
    );
  }

  final List<RotationSignature> signatures;
  switch (code) {
    case NexradRotationProduct.tvsCode:
      if (text.contains('NO TVS/ETVS')) {
        signatures = const [];
        break;
      }
      final declared = RegExp(
        r'Number of TVS/ETVS\s+(\d+)\s*/\s*(\d+)',
      ).firstMatch(text);
      if (declared == null) throw const UnreadableProduct('contagem de TVS');
      signatures = [
        for (final row in RegExp(
          r'P\s+(E?TVS)\s+(\S{1,2})\s+(\d{1,3})/\s*(\d{1,3})\s+(\d+)\s+(\d+)\s+[<>]?\s*\d+/',
        ).allMatches(text))
          signature(
            row,
            kind: row.group(1)!,
            storm: row.group(2)!,
            azimuth: 3,
            range: 4,
            delta: int.parse(row.group(6)!),
          ),
      ];
      final total =
          int.parse(declared.group(1)!) + int.parse(declared.group(2)!);
      if (total != signatures.length) {
        throw const UnreadableProduct('contagem de TVS não confere');
      }
    case NexradRotationProduct.mesocycloneCode:
      // Sem circulacao o produto termina apos os dois cabecalhos (120 bytes).
      if (declaredLength == 120) {
        signatures = const [];
        break;
      }
      if (!text.contains('MESOCYCLONE DETECTION ALGORITHM')) {
        throw const UnreadableProduct('tabela de mesociclones');
      }
      signatures = [
        for (final row in RegExp(
          r'P\s+(\d{1,3})\s+(\d{1,3})/\s*(\d{1,3})\s+(\d{1,2})[A-Z]?\s+([A-Z]\d)\s+(\d+)\s+(\d+)\s',
        ).allMatches(text))
          signature(
            row,
            kind: 'MESO',
            storm: row.group(5)!,
            azimuth: 2,
            range: 3,
            delta: int.parse(row.group(7)!),
            rank: int.parse(row.group(4)!),
          ),
      ];
      final candidates = RegExp(
        r'P\s+\d{1,3}\s+\d{1,3}/\s*\d{1,3}\s+\d',
      ).allMatches(text).length;
      if (signatures.isEmpty || candidates != signatures.length) {
        throw const UnreadableProduct('linhas de mesociclone');
      }
    default:
      throw UnreadableProduct('código $code');
  }
  return NexradRotationProduct(
    code: code,
    radarLatitude: latitude,
    radarLongitude: longitude,
    volumeTime: volumeTime,
    signatures: signatures,
  );
}

/// Pula o cabecalho WMO/AWIPS: duas linhas terminadas em CR CR LF.
int _messageStart(Uint8List bytes) {
  var lines = 0;
  for (var i = 2; i < bytes.length && i < 80; i++) {
    if (bytes[i] == 10 && bytes[i - 1] == 13 && bytes[i - 2] == 13) {
      if (++lines == 2) return i + 1;
    }
  }
  throw const UnreadableProduct('cabeçalho WMO');
}

const _earthRadiusKm = 6371.0;
double _rad(double degrees) => degrees * pi / 180;

(double, double) projectFrom(
  double latitude,
  double longitude,
  double azimuthDeg,
  double distanceKm,
) {
  final d = distanceKm / _earthRadiusKm;
  final lat1 = _rad(latitude);
  final az = _rad(azimuthDeg);
  final lat2 = asin(sin(lat1) * cos(d) + cos(lat1) * sin(d) * cos(az));
  final lon2 = _rad(longitude) +
      atan2(sin(az) * sin(d) * cos(lat1), cos(d) - sin(lat1) * sin(lat2));
  return (lat2 * 180 / pi, lon2 * 180 / pi);
}

double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  final a = pow(sin(_rad(lat2 - lat1) / 2), 2) +
      cos(_rad(lat1)) * cos(_rad(lat2)) * pow(sin(_rad(lon2 - lon1) / 2), 2);
  return 2 * _earthRadiusKm * asin(min(1, sqrt(a)));
}

class OfficialTornadoNotice {
  const OfficialTornadoNotice({
    required this.source,
    required this.area,
    required this.issuedAt,
    required this.validUntil,
    required this.tier,
    required this.basis,
    this.coversLocation = false,
  });

  final String source;
  final String area;
  final DateTime issuedAt;
  final DateTime validUntil;
  final EvidenceTier tier;
  final String basis;
  final bool coversLocation;
}

/// Avisos de tornado do NWS (GeoJSON de api.weather.gov/alerts/active).
///
/// So a etiqueta oficial `tornadoDetection` decide entre rotacao e
/// confirmacao. O campo CAP `certainty` nao serve para isso.
List<OfficialTornadoNotice> parseNwsTornadoWarnings(
  Map<String, dynamic> payload, {
  required DateTime now,
  double? latitude,
  double? longitude,
}) {
  final features = payload['features'];
  if (features is! List) throw const UnreadableProduct('avisos do NWS');
  final notices = <OfficialTornadoNotice>[];
  for (final feature in features.whereType<Map<String, dynamic>>()) {
    final p = feature['properties'];
    if (p is! Map<String, dynamic> ||
        p['event'] != 'Tornado Warning' ||
        p['status'] != 'Actual' ||
        (p['messageType'] != 'Alert' && p['messageType'] != 'Update')) {
      continue;
    }
    final sent = DateTime.tryParse('${p['sent']}');
    final until = DateTime.tryParse('${p['ends'] ?? p['expires']}');
    if (sent == null || until == null || !until.isAfter(now)) continue;
    final parameters = p['parameters'];
    final tag = parameters is Map ? parameters['tornadoDetection'] : null;
    final detection = tag is List && tag.isNotEmpty ? '${tag.first}' : '';
    final (tier, basis) = switch (detection) {
      'OBSERVED' => (
          EvidenceTier.confirmedTornado,
          'NWS: tornado observado (relato confiável ou detritos no radar)',
        ),
      'RADAR INDICATED' => (
          EvidenceTier.radarRotation,
          'NWS: indicado por radar, não confirmado',
        ),
      _ => (
          EvidenceTier.favorableConditions,
          'NWS: aviso de tornado sem método de detecção informado',
        ),
    };
    notices.add(
      OfficialTornadoNotice(
        source: 'NWS/NOAA',
        area: '${p['areaDesc'] ?? 'área não informada'}',
        issuedAt: sent.toUtc(),
        validUntil: until.toUtc(),
        tier: tier,
        basis: basis,
        coversLocation: latitude != null &&
            longitude != null &&
            geometryContains(feature['geometry'], latitude, longitude),
      ),
    );
  }
  return notices;
}

bool geometryContains(Object? geometry, double latitude, double longitude) {
  if (geometry is! Map) return false;
  final coordinates = geometry['coordinates'];
  if (coordinates is! List) return false;
  final polygons = switch (geometry['type']) {
    'Polygon' => [coordinates],
    'MultiPolygon' => coordinates,
    _ => const [],
  };
  for (final polygon in polygons) {
    if (polygon is! List || polygon.isEmpty || polygon.first is! List) continue;
    final ring = polygon.first as List;
    var inside = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final xi = (ring[i][0] as num).toDouble();
      final yi = (ring[i][1] as num).toDouble();
      final xj = (ring[j][0] as num).toDouble();
      final yj = (ring[j][1] as num).toDouble();
      if ((yi > latitude) != (yj > latitude) &&
          longitude < (xj - xi) * (latitude - yi) / (yj - yi) + xi) {
        inside = !inside;
      }
    }
    if (inside) return true;
  }
  return false;
}

/// Enderecos dos boletins VPHW51 no indice Atom da JMA, do mais novo ao antigo.
///
/// VPHW50 traz o mesmo aviso sem o campo de avistamento e e ignorado para nao
/// contar cada aviso duas vezes.
List<Uri> parseJmaTornadoFeed(String xml, {required DateTime since}) {
  if (!xml.contains('<feed')) throw const UnreadableProduct('índice da JMA');
  final found = <Uri>[];
  for (final entry in RegExp(r'<entry>.*?</entry>', dotAll: true).allMatches(xml)) {
    final body = entry.group(0)!;
    final id = RegExp(
      r'<id>(https://www\.data\.jma\.go\.jp/developer/xml/data/[0-9_]+_VPHW51_\d+\.xml)</id>',
    ).firstMatch(body)?.group(1);
    final updated = DateTime.tryParse(
      RegExp(r'<updated>(.*?)</updated>').firstMatch(body)?.group(1) ?? '',
    );
    if (id == null || updated == null || updated.isBefore(since)) continue;
    found.add(Uri.parse(id));
  }
  return found;
}

/// Aviso de tornado da JMA (竜巻注意情報, VPHW51).
///
/// Devolve `null` para treino, teste, cancelamento ou validade vencida. O
/// titulo diz "com avistamento" em TODO boletim VPHW51; so existe avistamento
/// quando ha o bloco `竜巻注意情報（目撃情報あり）` (JMA, informe tecnico 397).
OfficialTornadoNotice? parseJmaTornadoAdvisory(
  String xml, {
  required DateTime now,
}) {
  String? tag(String name) =>
      RegExp('<$name>([^<]*)</$name>').firstMatch(xml)?.group(1);
  if (tag('InfoKind') != '竜巻注意情報') {
    throw const UnreadableProduct('boletim da JMA');
  }
  if (tag('Status') != '通常' || tag('InfoType') == '取消') return null;
  final issued = DateTime.tryParse(tag('ReportDateTime') ?? '');
  final until = DateTime.tryParse(tag('ValidDateTime') ?? '');
  if (issued == null || until == null) {
    throw const UnreadableProduct('validade do boletim da JMA');
  }
  if (!until.isAfter(now)) return null;
  final headline =
      RegExp(r'<Headline>.*?</Headline>', dotAll: true).firstMatch(xml)?.group(0) ?? '';
  final areas = <String>[];
  for (final info in RegExp(
    r'<Information type="竜巻注意情報（一次細分区域等）">.*?</Information>',
    dotAll: true,
  ).allMatches(headline)) {
    areas.addAll(
      RegExp(r'<Area>\s*<Name>([^<]*)</Name>')
          .allMatches(info.group(0)!)
          .map((match) => match.group(1)!),
    );
  }
  final sighting = headline.contains('type="竜巻注意情報（目撃情報あり）"');
  return OfficialTornadoNotice(
    source: 'JMA',
    area: '${tag('EditorialOffice') ?? ''}: ${areas.join('、')}',
    issuedAt: issued.toUtc(),
    validUntil: until.toUtc(),
    tier: EvidenceTier.favorableConditions,
    basis: sighting
        ? 'JMA: aviso com relato visual; o relato não equivale a confirmação'
        : 'JMA: condições propícias a tornado ou rajada; sem relato visual',
  );
}
