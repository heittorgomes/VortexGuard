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
            onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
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
                final visible = all.where((m) => m.name.toLowerCase().contains(_query)).toList();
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
