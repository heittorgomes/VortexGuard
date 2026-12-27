import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'doppler_evidence_section.dart';
import 'services/doppler_evidence_service.dart';

class MapEvidencePanel extends StatefulWidget {
  const MapEvidencePanel({
    super.key,
    this.latitude,
    this.longitude,
    this.service,
  });

  final double? latitude;
  final double? longitude;

  /// Substitui a consulta real nos testes.
  final DopplerEvidenceService? service;

  static const entries = [
    (
      Icons.satellite_alt,
      'Satélite: nuvens da tempestade',
      'Mostra a tempestade vista de cima. Não localiza um funil abaixo da nuvem. Confira a hora da imagem na fonte oficial.',
      'https://satelite.inmet.gov.br/',
    ),
    (
      Icons.radar,
      'Radar: precipitação não é rotação',
      'A camada de chuva mostra a refletividade. A rotação só é consultada onde há fonte Doppler pública; estimativa ambiental não é medição de rotação.',
      'https://redemet.decea.mil.br/',
    ),
    (
      Icons.videocam_outlined,
      'Observação visual: nenhum registro revisado',
      'Não há câmera nem registro revisado ligado a este mapa. O ponto da câmera não indica o local do fenômeno.',
      '',
    ),
    (
      Icons.warning_amber,
      'Avisos meteorológicos oficiais',
      'A fonte oficial indica o tipo de aviso, a área e a validade.',
      'https://avisos.inmet.gov.br/',
    ),
  ];

  @override
  State<MapEvidencePanel> createState() => _MapEvidencePanelState();
}

class _MapEvidencePanelState extends State<MapEvidencePanel> {
  late final DopplerEvidenceService _service;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? DopplerEvidenceService();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de Evidências')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Dados ausentes não significam ausência de risco. '
            'Este painel não emite alertas de tornado.',
          ),
          const SizedBox(height: 12),
          DopplerEvidenceSection(
            service: _service,
            latitude: widget.latitude,
            longitude: widget.longitude,
          ),
          for (final (icon, title, description, url)
              in MapEvidencePanel.entries)
            Card(
              child: ListTile(
                leading: Icon(icon),
                title: Text(title),
                subtitle: Text(description),
                trailing: url.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Copiar link da fonte: $url',
                        icon: const Icon(Icons.link),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: url));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Link copiado.')),
                          );
                        },
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
