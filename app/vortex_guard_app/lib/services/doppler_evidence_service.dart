import 'dart:convert';

import 'package:http/http.dart' as http;

import 'doppler_products.dart';
import 'doppler_sites.dart';

/// Leitura de uma fonte oficial, com a hora em que o fenomeno foi observado.
class DopplerReport {
  const DopplerReport({
    required this.source,
    required this.tier,
    required this.summary,
    required this.url,
    this.observedAt,
    this.notices = const [],
  });

  final String source;
  final EvidenceTier tier;
  final String summary;
  final String url;
  final DateTime? observedAt;
  final List<OfficialTornadoNotice> notices;
}

/// Consulta fontes oficiais abertas. Somente leitura: nao dispara notificacao,
/// nao publica em MQTT e nao aciona sirene ou firmware.
class DopplerEvidenceService {
  DopplerEvidenceService({http.Client? client, DateTime Function()? clock})
      : _client = client ?? http.Client(),
        _clock = clock ?? DateTime.now;

  /// Varredura mais antiga que isto nao descreve a situacao atual.
  static const maxScanAge = Duration(minutes: 20);
  static const nexradRangeKm = 230.0;
  static const reflectivityRangeKm = 250.0;

  /// Forca minima que os proprios materiais do NWS usam para "moderado".
  static const minimumStrengthRank = 5;

  static const cangucu = DopplerSite('R12578316', -31.39, -52.70);
  static const _headers = {
    'User-Agent': 'VortexGuard/1.0 (github.com/heittorgomes/VortexGuard)',
  };
  static const _timeout = Duration(seconds: 20);

  final http.Client _client;
  final DateTime Function() _clock;

  void close() => _client.close();

  Future<List<DopplerReport>> worldwideNotices({
    double? latitude,
    double? longitude,
  }) =>
      Future.wait([_nws(latitude, longitude), _jma()]);

  Future<List<DopplerReport>> radarsNear(
    double latitude,
    double longitude,
  ) async {
    double away(DopplerSite site) =>
        distanceKm(latitude, longitude, site.latitude, site.longitude);
    List<DopplerSite> within(List<DopplerSite> sites, double km) =>
        sites.where((site) => away(site) <= km).toList()
          ..sort((a, b) => away(a).compareTo(away(b)));

    final nexrad = within(nexradSites, nexradRangeKm).take(2);
    final fmi = within(fmiSites, reflectivityRangeKm).take(1);
    final brazil = within(const [cangucu], reflectivityRangeKm);
    final reports = await Future.wait([
      for (final site in nexrad) ...[
        _nexrad(site, NexradRotationProduct.tvsCode, latitude, longitude),
        _nexrad(
          site,
          NexradRotationProduct.mesocycloneCode,
          latitude,
          longitude,
        ),
      ],
      for (final site in fmi) _fmi(site),
      for (final _ in brazil) _inpe(),
    ]);
    if (nexrad.isNotEmpty || fmi.isNotEmpty) return reports;
    return [
      const DopplerReport(
        source: 'Velocidade Doppler neste local',
        tier: EvidenceTier.unavailable,
        summary: 'Nenhuma fonte pública, gratuita e atual de velocidade radial '
            'foi comprovada para esta área. O app não sabe se há rotação aqui. '
            'Siga o serviço meteorológico oficial (no Brasil, INMET e Defesa '
            'Civil).',
        url: 'https://avisos.inmet.gov.br/',
      ),
      ...reports,
    ];
  }

  Future<DopplerReport> _guard(
    String source,
    String url,
    Future<DopplerReport> Function() read,
  ) async {
    try {
      return await read();
    } catch (error) {
      return DopplerReport(
        source: source,
        tier: EvidenceTier.unavailable,
        summary: error is UnreadableProduct
            ? '$error. Nada foi concluído a partir dele.'
            : 'Fonte não respondeu. Isso não significa ausência de risco.',
        url: url,
      );
    }
  }

  Future<http.Response> _get(Uri uri) async {
    final response = await _client.get(uri, headers: _headers).timeout(_timeout);
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return response;
  }

  Future<DopplerReport> _nexrad(
    DopplerSite site,
    int code,
    double latitude,
    double longitude,
  ) {
    final isTvs = code == NexradRotationProduct.tvsCode;
    final folder = isTvs ? 'DS.61tvs' : 'DS.141md';
    final source =
        'NEXRAD ${site.id} • ${isTvs ? 'vórtice (TVS)' : 'mesociclone'}';
    final url = 'https://tgftp.nws.noaa.gov/SL.us008001/DF.of/DC.radar/'
        '$folder/SI.${site.id.toLowerCase()}/sn.last';
    return _guard(source, url, () async {
      final product = parseNexradRotation((await _get(Uri.parse(url))).bodyBytes);
      if (product.code != code ||
          distanceKm(
                product.radarLatitude,
                product.radarLongitude,
                site.latitude,
                site.longitude,
              ) >
              5) {
        throw const UnreadableProduct('radar diferente do pedido');
      }
      final age = _clock().toUtc().difference(product.volumeTime);
      if (age > maxScanAge || age < const Duration(minutes: -5)) {
        return DopplerReport(
          source: source,
          tier: EvidenceTier.unavailable,
          summary: 'Este radar não publicou esse produto nos últimos '
              '${maxScanAge.inMinutes} minutos. A leitura antiga não foi usada.',
          url: url,
          observedAt: product.volumeTime,
        );
      }
      final relevant = product.signatures
          .where((s) => isTvs || s.strengthRank! >= minimumStrengthRank)
          .toList();
      double away(RotationSignature s) =>
          distanceKm(latitude, longitude, s.latitude, s.longitude);
      relevant.sort((a, b) => away(a).compareTo(away(b)));
      final String summary;
      if (relevant.isEmpty) {
        summary = isTvs
            ? 'O algoritmo não marcou vórtice nesta varredura. Tornados podem '
                'ocorrer sem TVS.'
            : 'Nenhuma circulação de força $minimumStrengthRank ou maior nesta '
                'varredura.';
      } else {
        final nearest = relevant.first;
        final delta = nearest.lowLevelDeltaKt!;
        summary = '${relevant.length} '
            '${relevant.length == 1 ? 'assinatura' : 'assinaturas'}. A mais '
            'próxima está a ${away(nearest).round()} km do local consultado '
            '(${nearest.latitude.toStringAsFixed(2)}, '
            '${nearest.longitude.toStringAsFixed(2)}), com diferença de '
            'velocidade de $delta kt (${(delta * 1.852).round()} km/h) no '
            'nível baixo. É saída de algoritmo, com muitos falsos alarmes '
            '(até eco de montanha); não confirma tornado.';
      }
      return DopplerReport(
        source: source,
        tier: relevant.isEmpty
            ? EvidenceTier.noSignature
            : EvidenceTier.radarRotation,
        summary: summary,
        url: url,
        observedAt: product.volumeTime,
      );
    });
  }

  Future<DopplerReport> _nws(double? latitude, double? longitude) {
    const url = 'https://api.weather.gov/alerts/active?event=Tornado%20Warning';
    const source = 'NWS/NOAA • avisos de tornado (EUA)';
    return _guard(source, url, () async {
      final response = await _get(Uri.parse(url));
      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      if (payload is! Map<String, dynamic>) {
        throw const UnreadableProduct('avisos do NWS');
      }
      return _noticeReport(
        source,
        url,
        parseNwsTornadoWarnings(
          payload,
          now: _clock(),
          latitude: latitude,
          longitude: longitude,
        ),
        DateTime.tryParse('${payload['updated']}'),
      );
    });
  }

  Future<DopplerReport> _jma() {
    const url = 'https://www.data.jma.go.jp/developer/xml/feed/extra.xml';
    const source = 'JMA • avisos de tornado (Japão)';
    return _guard(source, url, () async {
      final now = _clock();
      final feed = utf8.decode((await _get(Uri.parse(url))).bodyBytes);
      // Os avisos valem cerca de uma hora; duas cobrem qualquer atraso.
      final links = parseJmaTornadoFeed(
        feed,
        since: now.subtract(const Duration(hours: 2)),
      );
      final bulletins = await Future.wait(
        links.map((uri) async => utf8.decode((await _get(uri)).bodyBytes)),
      );
      final latest = <String, OfficialTornadoNotice>{};
      for (final xml in bulletins) {
        final notice = parseJmaTornadoAdvisory(xml, now: now);
        if (notice == null) continue;
        final office = notice.area.split(':').first;
        final known = latest[office];
        if (known == null || notice.issuedAt.isAfter(known.issuedAt)) {
          latest[office] = notice;
        }
      }
      return _noticeReport(
        source,
        url,
        latest.values.toList(),
        DateTime.tryParse(
          RegExp(r'<updated>(.*?)</updated>').firstMatch(feed)?.group(1) ?? '',
        ),
      );
    });
  }

  DopplerReport _noticeReport(
    String source,
    String url,
    List<OfficialTornadoNotice> notices,
    DateTime? updatedAt,
  ) {
    notices.sort((a, b) {
      if (a.coversLocation != b.coversLocation) return a.coversLocation ? -1 : 1;
      return b.tier.index.compareTo(a.tier.index);
    });
    final tier = notices.fold(
      EvidenceTier.noSignature,
      (top, notice) => notice.tier.index > top.index ? notice.tier : top,
    );
    return DopplerReport(
      source: source,
      tier: tier,
      summary: notices.isEmpty
          ? 'Nenhum aviso de tornado em vigor nesta fonte.'
          : '${notices.length} '
              '${notices.length == 1 ? 'aviso' : 'avisos'} em vigor.',
      url: url,
      observedAt: updatedAt?.toUtc(),
      notices: notices,
    );
  }

  Future<DopplerReport> _fmi(DopplerSite site) {
    const bucket =
        'https://fmi-opendata-radar-volume-hdf5.s3-eu-west-1.amazonaws.com/';
    final source = 'FMI ${site.id} • velocidade radial (Finlândia)';
    return _guard(source, bucket, () async {
      final observed = await _newest(
        (day) => Uri.parse(
          '$bucket?list-type=2&max-keys=1000&prefix='
          '${day.year}/${_two(day.month)}/${_two(day.day)}/${site.id}/',
        ),
        RegExp('/(\\d{12})_${site.id}_PVOL\\.h5'),
      );
      return DopplerReport(
        source: source,
        tier: EvidenceTier.unavailable,
        summary: observed == null
            ? 'Nenhum volume recente encontrado.'
            : 'O volume com velocidade radial (VRADH, m/s) está publicado, mas '
                'a FMI não fornece detecção de rotação e o VortexGuard ainda '
                'não a calcula.',
        url: 'https://en.ilmatieteenlaitos.fi/radar-data-on-aws-s3',
        observedAt: observed,
      );
    });
  }

  Future<DopplerReport> _inpe() {
    const root = 'https://dataserver.cptec.inpe.br/dataserver_dissm/radar/'
        'decea/cangucu/ppi/ppicz/';
    const source = 'INPE/DECEA Canguçu (RS) • chuva, sem velocidade';
    return _guard(source, root, () async {
      final observed = await _newest(
        (day) => Uri.parse(
          '$root${day.year}/${_two(day.month)}/?C=N;O=D&P='
          '${cangucu.id}_${day.year}${_two(day.month)}${_two(day.day)}*.png',
        ),
        RegExp('${cangucu.id}_(\\d{12})\\.png'),
      );
      return DopplerReport(
        source: source,
        tier: EvidenceTier.unavailable,
        summary: observed == null
            ? 'Nenhuma imagem recente encontrada.'
            : 'Há imagem de refletividade (intensidade da chuva). Ela não mede '
                'vento nem rotação.',
        url: root,
        observedAt: observed,
      );
    });
  }

  /// Hora mais recente listada hoje (UTC) ou, logo apos a virada, ontem.
  Future<DateTime?> _newest(
    Uri Function(DateTime day) listing,
    RegExp stamp,
  ) async {
    final today = _clock().toUtc();
    for (final day in [today, today.subtract(const Duration(days: 1))]) {
      final body = (await _get(listing(day))).body;
      final stamps = stamp.allMatches(body).map((m) => m.group(1)!).toList()
        ..sort();
      if (stamps.isEmpty) continue;
      final s = stamps.last;
      return DateTime.utc(
        int.parse(s.substring(0, 4)),
        int.parse(s.substring(4, 6)),
        int.parse(s.substring(6, 8)),
        int.parse(s.substring(8, 10)),
        int.parse(s.substring(10, 12)),
      );
    }
    return null;
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
