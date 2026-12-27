import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/doppler_evidence_service.dart';
import 'services/doppler_products.dart';

/// Mostra o que as fontes oficiais permitem afirmar agora, com hora e origem.
class DopplerEvidenceSection extends StatefulWidget {
  const DopplerEvidenceSection({
    super.key,
    required this.service,
    this.latitude,
    this.longitude,
  });

  final DopplerEvidenceService service;
  final double? latitude;
  final double? longitude;

  @override
  State<DopplerEvidenceSection> createState() => _DopplerEvidenceSectionState();
}

class _DopplerEvidenceSectionState extends State<DopplerEvidenceSection> {
  static const _refreshInterval = Duration(minutes: 5);
  Timer? _timer;
  bool _loading = false;
  List<DopplerReport> _near = const [];
  List<DopplerReport> _world = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _timer = Timer.periodic(_refreshInterval, (_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() => _loading = true);
    final latitude = widget.latitude;
    final longitude = widget.longitude;
    final (near, world) = await (
      latitude == null || longitude == null
          ? Future.value(const <DopplerReport>[])
          : widget.service.radarsNear(latitude, longitude),
      widget.service.worldwideNotices(latitude: latitude, longitude: longitude),
    ).wait;
    if (!mounted) return;
    setState(() {
      _near = near;
      _world = world;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Radar perto do local', style: titles)),
            if (_loading)
              const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                tooltip: 'Consultar as fontes de novo',
                onPressed: _load,
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        if (widget.latitude == null || widget.longitude == null)
          const Text('Escolha uma localidade para consultar os radares.'),
        for (final report in _near) _ReportCard(report),
        const SizedBox(height: 12),
        Text('Avisos oficiais de tornado no mundo', style: titles),
        const Text('Cobertura atual: Estados Unidos e Japão.'),
        for (final report in _world) _ReportCard(report),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(this.report);

  static const _visibleNotices = 8;
  final DopplerReport report;

  static (IconData, Color) _look(EvidenceTier tier) => switch (tier) {
        EvidenceTier.unavailable => (Icons.help_outline, Colors.grey),
        EvidenceTier.noSignature => (Icons.remove_circle_outline, Colors.blueGrey),
        EvidenceTier.favorableConditions => (Icons.cloud_outlined, Colors.amber),
        EvidenceTier.radarRotation => (Icons.cyclone, Colors.orange),
        EvidenceTier.confirmedTornado => (Icons.report, Colors.red),
      };

  static String _utc(DateTime time) {
    final t = time.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)} UTC';
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _look(report.tier);
    final observed = report.observedAt;
    final hidden = report.notices.length - _visibleNotices;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(report.source),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              report.tier.label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(report.summary),
            for (final notice in report.notices.take(_visibleNotices))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${notice.coversLocation ? 'INCLUI O LOCAL CONSULTADO • ' : ''}'
                  '${notice.area}\n${notice.basis}\n'
                  'Válido até ${_utc(notice.validUntil)}',
                ),
              ),
            if (hidden > 0) Text('Mais $hidden na fonte oficial.'),
            Text(
              observed == null
                  ? 'Hora da fonte: não informada'
                  : 'Hora da fonte: ${_utc(observed)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Copiar link da fonte: ${report.url}',
          icon: const Icon(Icons.link),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: report.url));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Link copiado.')),
            );
          },
        ),
      ),
    );
  }
}
