import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/map_evidence_panel.dart';

void main() {
  testWidgets('separa observação de estimativa sem alertar', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MapEvidencePanel()));
    expect(find.text('Mapa de Evidências'), findsOneWidget);
    expect(find.textContaining('não emite alertas'), findsOneWidget);
    expect(find.text('Satélite: nuvens da tempestade'), findsOneWidget);
    expect(
      find.textContaining('Doppler de velocidade não estão integrados'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Observação visual: nenhum registro revisado'),
      100,
    );
    expect(
      find.text('Observação visual: nenhum registro revisado'),
      findsOneWidget,
    );
  });
}
