import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/screens/live_circuit_screen.dart';

void main() {
  testWidgets('atualiza vento, pressão e resposta sem serviços externos', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LiveCircuitScreen()));
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('25 km/h • 1013 hPa'), findsOneWidget);

    final windControl = find.byType(Slider).at(0);
    final pressureControl = find.byType(Slider).at(1);
    tester.widget<Slider>(windControl).onChanged!(85);
    await tester.pump();
    expect(find.text('Atenção'), findsOneWidget);

    tester.widget<Slider>(pressureControl).onChangeStart!(1013);
    tester.widget<Slider>(pressureControl).onChanged!(998);
    await tester.pump();
    expect(find.text('Previsão'), findsOneWidget);
    expect(find.text('Queda no ajuste de pressão: 15 hPa'), findsOneWidget);

    tester.widget<Slider>(pressureControl).onChanged!(990);
    await tester.pump();
    expect(find.text('Padrão de tornado'), findsOneWidget);

    tester.widget<Slider>(pressureControl).onChanged!(949);
    await tester.pump();
    expect(find.text('Perigo'), findsOneWidget);
    expect(find.text('85 km/h • 949 hPa'), findsOneWidget);

    final reset = find.text('Redefinir valores');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('25 km/h • 1013 hPa'), findsOneWidget);
  });
}
