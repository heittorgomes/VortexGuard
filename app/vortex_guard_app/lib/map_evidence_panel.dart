import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MapEvidencePanel extends StatelessWidget {
  const MapEvidencePanel({super.key});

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
      'A camada de chuva mostra a refletividade. Dados Doppler de velocidade não estão integrados; estimativa ambiental não é medição de rotação.',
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
          for (final (icon, title, description, url) in entries)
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
