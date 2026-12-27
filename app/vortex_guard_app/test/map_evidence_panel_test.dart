import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vortex_guard_app/map_evidence_panel.dart';
import 'package:vortex_guard_app/services/doppler_evidence_service.dart';

void main() {
  testWidgets('separa observação de estimativa sem alertar', (tester) async {
    final service = DopplerEvidenceService(
      client: MockClient((_) async => http.Response('', 503)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MapEvidencePanel(
          latitude: -27.1004,
          longitude: -52.6152,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mapa de Evidências'), findsOneWidget);
    expect(find.textContaining('não emite alertas'), findsOneWidget);
    expect(find.textContaining('não sabe se há rotação aqui'), findsOneWidget);
    for (final text in [
      'NWS/NOAA • avisos de tornado (EUA)',
      'JMA • avisos de tornado (Japão)',
      'Satélite: nuvens da tempestade',
      'Radar: precipitação não é rotação',
      'Observação visual: nenhum registro revisado',
    ]) {
      await tester.scrollUntilVisible(find.text(text), 100);
      expect(find.text(text), findsOneWidget);
    }
    expect(find.textContaining('CONFIRMADO'), findsNothing);
  });
}
