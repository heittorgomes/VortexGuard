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
}
