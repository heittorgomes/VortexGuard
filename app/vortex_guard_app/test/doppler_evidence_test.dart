import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vortex_guard_app/services/doppler_evidence_service.dart';
import 'package:vortex_guard_app/services/doppler_products.dart';

Uint8List _bytes(String name) =>
    File('test/fixtures/doppler/$name').readAsBytesSync();
String _text(String name) => utf8.decode(_bytes(name));

const _tvs = 'PAH_NTV_2021_12_11_03_29_39';
const _meso = 'PAH_NMD_2021_12_11_03_29_39';
const _jma = 'jma_VPHW51_20261226183307.xml';
const _mayfield = (36.7418, -88.6367);
final _duringMayfield = DateTime.utc(2021, 12, 11, 3, 36);
final _duringFukui = DateTime.utc(2026, 12, 26, 18, 45);

Map<String, dynamic> _nws() =>
    jsonDecode(_text('nws_tornado_warning.json')) as Map<String, dynamic>;
Map<String, dynamic> _nwsProperties(Map<String, dynamic> payload) =>
    (payload['features'] as List).first['properties'] as Map<String, dynamic>;
DateTime _nwsNow() => DateTime.parse(_nwsProperties(_nws())['sent'] as String)
    .add(const Duration(minutes: 2));

void main() {
  group('NEXRAD com arquivos reais', () {
    test('localiza o TVS de Mayfield no horário e no lugar certos', () {
      final product = parseNexradRotation(_bytes(_tvs));
      expect(product.volumeTime, DateTime.utc(2021, 12, 11, 3, 29, 39));
      final tvs = product.signatures.single;
      expect((tvs.kind, tvs.stormId), ('TVS', 'W0'));
      expect((tvs.azimuthDeg, tvs.rangeNm), (155, 20));
      expect(tvs.lowLevelDeltaKt, 158);
      expect(
        distanceKm(tvs.latitude, tvs.longitude, _mayfield.$1, _mayfield.$2),
        lessThan(6),
      );
    });

    test('lê todas as circulações e a força do mesociclone', () {
      final product = parseNexradRotation(_bytes(_meso));
      expect(product.signatures.map((s) => s.strengthRank), [12, 5, 5, 5]);
      expect(product.signatures.first.stormId, 'W0');
    });

    test('produto sem assinatura é leitura válida e vazia', () {
      expect(parseNexradRotation(_bytes('KTLX_NTV_sem_tvs')).signatures, isEmpty);
      expect(
        parseNexradRotation(_bytes('KTLX_NMD_sem_circulacao')).signatures,
        isEmpty,
      );
    });

    test('produto corrompido nunca vira "sem rotação"', () {
      final truncated = Uint8List.sublistView(_bytes(_tvs), 0, 900);
      expect(
        () => parseNexradRotation(truncated),
        throwsA(isA<UnreadableProduct>()),
      );
      final missingRow = latin1
          .decode(_bytes(_tvs))
          .replaceFirst('P  TVS    W0', 'P  ???    W0');
      expect(
        () => parseNexradRotation(latin1.encode(missingRow)),
        throwsA(isA<UnreadableProduct>()),
      );
      expect(
        () => parseNexradRotation(utf8.encode('<html>erro</html>')),
        throwsA(isA<UnreadableProduct>()),
      );
    });
  });

  group('Avisos do NWS', () {
    test('indicado por radar não é confirmação, mesmo com certainty Observed', () {
      final payload = _nws();
      _nwsProperties(payload)['certainty'] = 'Observed';
      final notice =
          parseNwsTornadoWarnings(payload, now: _nwsNow()).single;
      expect(notice.tier, EvidenceTier.radarRotation);
      expect(notice.coversLocation, isFalse);
    });

    test('só a etiqueta OBSERVED confirma (variação de um aviso real)', () {
      final payload = _nws();
      (_nwsProperties(payload)['parameters'] as Map)['tornadoDetection'] = [
        'OBSERVED',
      ];
      expect(
        parseNwsTornadoWarnings(payload, now: _nwsNow()).single.tier,
        EvidenceTier.confirmedTornado,
      );
    });

    test('ignora vencido, cancelado e exercício', () {
      expect(
        parseNwsTornadoWarnings(
          _nws(),
          now: _nwsNow().add(const Duration(days: 1)),
        ),
        isEmpty,
      );
      for (final (key, value) in [
        ('messageType', 'Cancel'),
        ('status', 'Exercise'),
      ]) {
        final payload = _nws();
        _nwsProperties(payload)[key] = value;
        expect(parseNwsTornadoWarnings(payload, now: _nwsNow()), isEmpty);
      }
    });

    test('reconhece ponto dentro e fora do polígono', () {
      const square = {
        'type': 'Polygon',
        'coordinates': [
          [
            [0, 0],
            [10, 0],
            [10, 10],
            [0, 10],
            [0, 0],
          ],
        ],
      };
      expect(geometryContains(square, 5, 5), isTrue);
      expect(geometryContains(square, 15, 5), isFalse);
      expect(geometryContains(null, 5, 5), isFalse);
    });
  });

  group('Avisos da JMA', () {
    test('título "com avistamento" sem o bloco não vira avistamento', () {
      final xml = _text(_jma);
      expect(xml, contains('目撃情報付き'));
      final notice = parseJmaTornadoAdvisory(xml, now: _duringFukui)!;
      expect(notice.tier, EvidenceTier.favorableConditions);
      expect(notice.basis, contains('sem relato visual'));
      expect(notice.area, '福井地方気象台: 嶺北');
      expect(notice.validUntil, DateTime.utc(2026, 12, 26, 19, 40));
    });

    test('avistamento real é relatado, sem virar confirmação (variação)', () {
      final xml = _text(_jma).replaceFirst(
        '</Headline>',
        '<Information type="竜巻注意情報（目撃情報あり）"></Information></Headline>',
      );
      final notice = parseJmaTornadoAdvisory(xml, now: _duringFukui)!;
      expect(notice.basis, contains('relato visual'));
      expect(notice.basis, contains('não equivale a confirmação'));
      expect(notice.tier, EvidenceTier.favorableConditions);
    });

    test('ignora treino, cancelamento e validade vencida', () {
      final xml = _text(_jma);
      expect(
        parseJmaTornadoAdvisory(
          xml.replaceFirst('通常', '訓練'),
          now: _duringFukui,
        ),
        isNull,
      );
      expect(
        parseJmaTornadoAdvisory(
          xml.replaceFirst('<InfoType>発表', '<InfoType>取消'),
          now: _duringFukui,
        ),
        isNull,
      );
      expect(
        parseJmaTornadoAdvisory(xml, now: DateTime.utc(2026, 12, 26, 20)),
        isNull,
      );
    });
  });

  group('Serviço', () {
    DopplerEvidenceService service(
      Future<http.Response> Function(http.Request) answer,
      DateTime now,
    ) =>
        DopplerEvidenceService(client: MockClient(answer), clock: () => now);

    Future<http.Response> paducah(http.Request request) async {
      if (!request.url.path.contains('SI.kpah')) return http.Response('', 404);
      return http.Response.bytes(
        _bytes(request.url.path.contains('DS.61tvs') ? _tvs : _meso),
        200,
      );
    }

    test('indica rotação com hora e fonte, sem confirmar tornado', () async {
      final reports = await service(paducah, _duringMayfield)
          .radarsNear(_mayfield.$1, _mayfield.$2);
      final tvs = reports.firstWhere((r) => r.source.contains('KPAH • vórtice'));
      expect(tvs.tier, EvidenceTier.radarRotation);
      expect(tvs.summary, contains('não confirma tornado'));
      expect(tvs.observedAt, DateTime.utc(2021, 12, 11, 3, 29, 39));
      expect(
        reports.map((r) => r.tier),
        isNot(contains(EvidenceTier.confirmedTornado)),
      );
    });

    test('varredura antiga não é usada', () async {
      final reports = await service(
        paducah,
        _duringMayfield.add(const Duration(hours: 1)),
      ).radarsNear(_mayfield.$1, _mayfield.$2);
      expect(reports.map((r) => r.tier).toSet(), {EvidenceTier.unavailable});
    });

    test('falha de rede fica indisponível, nunca "nada indicado"', () async {
      final offline = service(
        (_) async => throw http.ClientException('sem rede'),
        _duringMayfield,
      );
      final reports = [
        ...await offline.radarsNear(_mayfield.$1, _mayfield.$2),
        ...await offline.worldwideNotices(),
      ];
      expect(reports.map((r) => r.tier).toSet(), {EvidenceTier.unavailable});
    });

    test('Sul do Brasil: declara a lacuna e não infere rotação da chuva', () async {
      final reports = await service(
        (request) async => http.Response(
          '<a href="R12578316_202612271630.png">',
          200,
        ),
        DateTime.utc(2026, 12, 27, 16, 47),
      ).radarsNear(-31.7654, -52.3376);
      expect(reports, hasLength(2));
      expect(reports.map((r) => r.tier).toSet(), {EvidenceTier.unavailable});
      expect(reports.first.summary, contains('não sabe se há rotação'));
      expect(reports.last.observedAt, DateTime.utc(2026, 12, 27, 16, 30));
    });
  });
}
