// Consulta as fontes reais agora e imprime o que o app mostraria.
// Uso: dart run tools/doppler_live_check.dart [latitude longitude]
// ignore_for_file: avoid_print
import 'package:vortex_guard_app/services/doppler_evidence_service.dart';

Future<void> main(List<String> args) async {
  final service = DopplerEvidenceService();
  final places = args.length == 2
      ? [('Local informado', double.parse(args[0]), double.parse(args[1]))]
      : const [
          ('Chapecó, SC', -27.1004, -52.6152),
          ('Pelotas, RS', -31.7654, -52.3376),
          ('Cascavel, PR', -24.9573, -53.4591),
          ('Oklahoma City, EUA', 35.4676, -97.5164),
          ('Helsinque, Finlândia', 60.1699, 24.9384),
          ('Tóquio, Japão', 35.6762, 139.6503),
        ];
  print('Consulta em ${DateTime.now().toUtc().toIso8601String()}');
  void show(DopplerReport r) {
    print('  [${r.tier.label}] ${r.source} | ${r.observedAt ?? 'sem hora'}');
    print('    ${r.summary}');
    for (final n in r.notices) {
      print('    - ${n.area} | ${n.basis} | até ${n.validUntil}');
    }
  }

  for (final (name, latitude, longitude) in places) {
    print('\n$name');
    (await service.radarsNear(latitude, longitude)).forEach(show);
  }
  print('\nAvisos oficiais');
  (await service.worldwideNotices()).forEach(show);
  service.close();
}
