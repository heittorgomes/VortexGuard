import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Directory only; these records are not observations or tornado detections.
class RegionalMunicipality {
  const RegionalMunicipality(this.id, this.name, this.state);
  final int id;
  final String name;
  final int state;

  static const states = {
    31: 'Minas Gerais',
    41: 'Paraná',
    42: 'Santa Catarina',
    43: 'Rio Grande do Sul',
  };

  static const stateAbbreviations = {31: 'MG', 41: 'PR', 42: 'SC', 43: 'RS'};

  static String normalized(String value) {
    const accents = 'áâãàéêíóôõúüç';
    const plain = 'aaaaeeiooouuc';
    var result = value.trim().toLowerCase();
    for (var i = 0; i < accents.length; i++) {
      result = result.replaceAll(accents[i], plain[i]);
    }
    return result.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// A regional query includes an explicit Brazilian state, not just a name.
  static (String, int)? qualifiedPlace(String query) {
    final parts = query.split(',').map((part) => part.trim()).toList();
    if (parts.length != 3 || parts.first.isEmpty ||
        normalized(parts.last) != 'brasil') {
      return null;
    }
    for (final entry in states.entries) {
      if (normalized(parts[1]) == normalized(entry.value)) {
        return (parts.first, entry.key);
      }
    }
    return null;
  }

  /// Accept a unique, exact municipality-name/UF/country match with
  /// usable coordinates. A point is not coverage of an entire municipality.
  static (double, double, String) resolveGeocode(
    List<dynamic> results,
    String query,
  ) {
    final place = qualifiedPlace(query);
    if (place == null) throw ArgumentError.value(query);
    final coordinates = <(double, double)>{};
    for (final row in results.whereType<Map<String, dynamic>>()) {
      if (row['country_code'] != 'BR' ||
          normalized(row['name']?.toString() ?? '') != normalized(place.$1) ||
          normalized(row['admin1']?.toString() ?? '') !=
              normalized(states[place.$2]!)) {
        continue;
      }
      // The selected location is a settlement, not an administrative centroid.
      final feature = row['feature_code'];
      if (feature is! String || !feature.startsWith('PPL')) continue;
      final lat = row['latitude'];
      final lon = row['longitude'];
      if (lat is! num || lon is! num || !lat.isFinite || !lon.isFinite ||
          lat.abs() > 90 || lon.abs() > 180) {
        continue;
      }
      coordinates.add((lat.toDouble(), lon.toDouble()));
    }
    if (coordinates.length != 1) {
      throw StateError('Localidade sem coordenada única verificada');
    }
    final point = coordinates.single;
    return (point.$1, point.$2, query.trim());
  }

  /// True: exact name and UF backed by a municipal code with the right prefix.
  /// False: all entries were understood, but none matched.
  /// Null: association cannot be established from the supplied text.
  static bool? matchesOfficialMunicipality(String query, String entries) {
    final place = qualifiedPlace(query);
    if (place == null) return null;
    final record = RegExp(r'^(.+?)\s*-\s*([a-zA-Z]{2})\s*\(([0-9]{7})\)$');
    var unknown = false;
    for (final item in entries.split(',')) {
      final match = record.firstMatch(item.trim());
      if (match == null) {
        unknown = true;
        continue;
      }
      final code = int.parse(match.group(3)!);
      if (normalized(match.group(1)!) == normalized(place.$1) &&
          match.group(2)!.toUpperCase() == stateAbbreviations[place.$2]) {
        if (code ~/ 100000 == place.$2) return true;
        unknown = true;
      }
    }
    return unknown ? null : false;
  }

  String get query => '$name, ${states[state]}, Brasil';

  static List<RegionalMunicipality> parse(Object? data, int state) {
    if (!states.containsKey(state) || data is! List || data.isEmpty) {
      throw const FormatException('Cadastro municipal indisponível');
    }
    final byId = <int, RegionalMunicipality>{};
    for (final row in data) {
      if (row is! Map || row['id'] is! int || row['nome'] is! String) {
        throw const FormatException('Registro municipal inválido');
      }
      final id = row['id'] as int;
      final name = (row['nome'] as String).trim();
      if (id ~/ 100000 != state || name.isEmpty || byId.containsKey(id)) {
        throw const FormatException('Identificador municipal inválido');
      }
      byId[id] = RegionalMunicipality(id, name, state);
    }
    return byId.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  static Future<List<RegionalMunicipality>> fetch(int state) async {
    if (!states.containsKey(state)) throw ArgumentError.value(state);
    final response = await http.get(Uri.https(
      'servicodados.ibge.gov.br',
      '/api/v1/localidades/estados/$state/municipios',
    )).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw StateError('IBGE indisponível');
    }
    return parse(jsonDecode(utf8.decode(response.bodyBytes)), state);
  }
}

class RegionalMunicipalityDialog extends StatefulWidget {
  const RegionalMunicipalityDialog({super.key});

  @override
  State<RegionalMunicipalityDialog> createState() =>
      _RegionalMunicipalityDialogState();
}

class _RegionalMunicipalityDialogState extends State<RegionalMunicipalityDialog> {
  int _state = 31;
  String _query = '';
  late Future<List<RegionalMunicipality>> _municipalities;

  @override
  void initState() {
    super.initState();
    _municipalities = RegionalMunicipality.fetch(_state);
  }

  void _load(int state) {
    setState(() {
      _state = state;
      _municipalities = RegionalMunicipality.fetch(state);
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Municípios • Minas Gerais e Sul'),
    content: SizedBox(
      width: 460,
      height: MediaQuery.sizeOf(context).height * 0.55,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButton<int>(
            isExpanded: true,
            value: _state,
            items: RegionalMunicipality.states.entries.map((e) =>
              DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (value) { if (value != null) _load(value); },
          ),
          TextField(
            decoration: const InputDecoration(labelText: 'Buscar município'),
            onChanged: (value) => setState(() => _query = RegionalMunicipality.normalized(value)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Cadastro do IBGE. Escolha um município para monitorar; o cadastro não significa cobertura de radar.', style: TextStyle(fontSize: 12)),
          ),
          Expanded(
            child: FutureBuilder<List<RegionalMunicipality>>(
              key: ValueKey(_state),
              future: _municipalities,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return Center(child: TextButton(
                    onPressed: () => _load(_state),
                    child: const Text('Cadastro indisponível • Tentar novamente'),
                  ));
                }
                final all = snapshot.data!;
                final visible = all.where((m) => RegionalMunicipality.normalized(m.name).contains(_query)).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${visible.length} de ${all.length} municípios'),
                    Expanded(
                      child: visible.isEmpty
                        ? const Center(child: Text('Nenhum município encontrado'))
                        : ListView.builder(
                            itemCount: visible.length,
                            itemBuilder: (context, index) {
                              final municipality = visible[index];
                              return ListTile(
                                title: Text(municipality.name),
                                subtitle: Text('IBGE ${municipality.id}'),
                                onTap: () => Navigator.pop(context, municipality.query),
                              );
                            },
                          ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR'))],
  );
}

/// Credits shown at the point of use; no extra dependency or external action.
class WeatherSourceCredits extends StatelessWidget {
  const WeatherSourceCredits({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.info_outline, size: 16),
    label: const Text('Fontes: IBGE · Open-Meteo · GeoNames'),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fontes e licenças dos dados'),
        content: const SingleChildScrollView(
          child: SelectableText(
            'Cadastro municipal: IBGE — '
            'https://servicodados.ibge.gov.br/api/docs/localidades\n\n'
            'Geocodificação: GeoNames (https://www.geonames.org/) via '
            'Open-Meteo (https://open-meteo.com/). '
            'GeoNames e dados meteorológicos: CC BY 4.0 — '
            'https://creativecommons.org/licenses/by/4.0/\n'
            'API de geocodificação: CC BY-NC 4.0 — '
            'https://creativecommons.org/licenses/by-nc/4.0/\n\n'
            'O VortexGuard filtra, ordena e associa os dados às suas análises '
            'experimentais. A API gratuita do Open-Meteo é reservada ao '
            'uso não comercial: https://open-meteo.com/en/terms\n\n'
            'Nenhuma fonte endossa o VortexGuard. Cadastro e previsão não '
            'comprovam detecção de tornado. Consulte o INMET e a Defesa Civil.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('FECHAR'),
          ),
        ],
      ),
    ),
  );
}
