import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vortex_guard_app/services/regional_municipalities.dart';

void main() {
  test('todas as quatro UFs são habilitadas', () {
    expect(RegionalMunicipality.states.keys, unorderedEquals([31, 41, 42, 43]));
  });
  test('registros do IBGE são ordenados e qualificados pela UF', () {
    final list = RegionalMunicipality.parse([
      {'id': 4106902, 'nome': 'Curitiba'},
      {'id': 4104808, 'nome': 'Cascavel'},
    ], 41);
    expect(list.map((m) => m.name), ['Cascavel', 'Curitiba']);
    expect(list.last.query, 'Curitiba, Paraná, Brasil');
  });
  test('rejeita registro de outra UF, vazio e duplicado', () {
    expect(() => RegionalMunicipality.parse([
      {'id': 4205407, 'nome': 'Florianópolis'}
    ], 41), throwsFormatException);
    expect(() => RegionalMunicipality.parse([], 43), throwsFormatException);
    expect(() => RegionalMunicipality.parse([
      {'id': 4314902, 'nome': 'Porto Alegre'},
      {'id': 4314902, 'nome': 'Porto Alegre'},
    ], 43), throwsFormatException);
  });
  test('não limita a quantidade de municípios', () {
    final rows = List.generate(400, (i) => {'id': 4100000+i, 'nome': 'Município $i'});
    expect(RegionalMunicipality.parse(rows, 41), hasLength(400));
  });

  test('normaliza busca acentuada e mantém a UF explícita', () {
    expect(RegionalMunicipality.normalized('  São  João '), 'sao joao');
    expect(RegionalMunicipality.qualifiedPlace('Londrina, Paraná, Brasil'),
        ('Londrina', 41));
    expect(RegionalMunicipality.qualifiedPlace('Londrina, Brasil'), isNull);
  });

  Map<String, dynamic> location({
    String name = 'Santa Maria',
    String state = 'Rio Grande do Sul',
    String country = 'BR',
    String feature = 'PPL',
    double lat = -29.68,
    double lon = -53.81,
  }) => {
    'name': name,
    'admin1': state,
    'country_code': country,
    'feature_code': feature,
    'latitude': lat,
    'longitude': lon,
  };

  const santaMaria = 'Santa Maria, Rio Grande do Sul, Brasil';
  test('geocodificação não escolhe homônimo, prefixo ou centroide', () {
    expect(
      RegionalMunicipality.resolveGeocode([
        location(state: 'Santa Catarina'),
        location(name: 'Santa Maria do Herval'),
        location(country: 'AR'),
        location(feature: 'ADM2'),
        location(),
      ], santaMaria),
      (-29.68, -53.81, santaMaria),
    );
  });
  test('geocodificação recusa ambiguidade, dados ausentes e posição inválida', () {
    expect(() => RegionalMunicipality.resolveGeocode([
      location(), location(lon: -53.7),
    ], santaMaria), throwsStateError);
    expect(() => RegionalMunicipality.resolveGeocode([
      location(lat: double.nan), location(lon: 181),
    ], santaMaria), throwsStateError);
    expect(() => RegionalMunicipality.resolveGeocode([
      location(state: 'Santa Catarina'),
    ], santaMaria), throwsStateError);
  });
  test('associação de aviso regional exige nome completo, UF e código', () {
    // Exemplo sintético: não é um boletim ativo ou dado de radar.
    expect(RegionalMunicipality.matchesOfficialMunicipality(
        santaMaria, 'Santa Maria - RS (4316907)'), isTrue);
    expect(RegionalMunicipality.matchesOfficialMunicipality(
        santaMaria, 'Santa Maria do Herval - RS (4316956)'), isFalse);
    expect(RegionalMunicipality.matchesOfficialMunicipality(
        santaMaria, 'Santa Maria - SC (4200000)'), isFalse);
    expect(RegionalMunicipality.matchesOfficialMunicipality(
        santaMaria, 'Santa Maria - RS (4200000)'), isNull);
    expect(RegionalMunicipality.matchesOfficialMunicipality(
        santaMaria, 'Santa Maria'), isNull);
    expect(RegionalMunicipality.matchesOfficialMunicipality(
        santaMaria, ''), isNull);
  });
  testWidgets('créditos são visíveis e mostram licença e condições', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: WeatherSourceCredits()),
    ));
    await tester.tap(find.text('Fontes: IBGE · Open-Meteo · GeoNames'));
    await tester.pumpAndSettle();
    expect(find.text('Fontes e licenças dos dados'), findsOneWidget);
    final credits = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(credits.data, contains('https://creativecommons.org/licenses/by/4.0/'));
    expect(credits.data, contains('https://creativecommons.org/licenses/by-nc/4.0/'));
    expect(credits.data, contains('uso não comercial'));
    expect(credits.data, contains('https://www.geonames.org/'));
    await tester.tap(find.text('FECHAR'));
    await tester.pumpAndSettle();
    expect(find.text('Fontes e licenças dos dados'), findsNothing);
  });
}
