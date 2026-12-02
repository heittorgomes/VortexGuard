import 'package:flutter/material.dart';

import '../services/hardware_telemetry_service.dart';

enum _CircuitLevel {
  normal('Normal', [Colors.greenAccent]),
  attention('Atenção', [Colors.amberAccent]),
  prediction('Previsão', [Colors.lightBlueAccent]),
  tornadoPattern('Padrão de tornado', [
    Colors.redAccent,
    Colors.lightBlueAccent,
  ]),
  danger('Perigo', [Colors.redAccent]);

  const _CircuitLevel(this.label, this.lights);

  final String label;
  final List<Color> lights;

  // Same thresholds and precedence as classify_risk in main_proteus.c.
  static _CircuitLevel classify(int wind, int pressure, int pressureDrop) {
    if (wind > 110 || pressure < 950) return danger;
    if ((wind >= 95 && pressure <= 960) || (wind >= 80 && pressureDrop >= 20)) {
      return tornadoPattern;
    }
    if ((wind >= 70 && pressureDrop >= 8) || (wind >= 60 && pressure <= 975)) {
      return prediction;
    }
    if (wind > 80 || pressure < 980) return attention;
    return normal;
  }
}

class LiveCircuitScreen extends StatefulWidget {
  const LiveCircuitScreen({super.key});

  @override
  State<LiveCircuitScreen> createState() => _LiveCircuitScreenState();
}

class _LiveCircuitScreenState extends State<LiveCircuitScreen> {
  static const _initialWind = 25;
  static const _initialPressure = 1013;

  int _wind = _initialWind;
  int _pressure = _initialPressure;
  int _pressureStart = _initialPressure;

  void _reset() {
    setState(() {
      _wind = _initialWind;
      _pressure = _initialPressure;
      _pressureStart = _initialPressure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pressureDrop = _pressure < _pressureStart
        ? _pressureStart - _pressure
        : 0;
    final level = _CircuitLevel.classify(_wind, _pressure, pressureDrop);
    final theme = Theme.of(context);
    const indicators = [
      (label: 'Verde', color: Colors.greenAccent),
      (label: 'Amarelo', color: Colors.amberAccent),
      (label: 'Vermelho', color: Colors.redAccent),
      (label: 'Azul', color: Colors.lightBlueAccent),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Circuito ao vivo')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Simulação local. Ajuste o vento e a pressão para ver a '
                    'resposta do circuito didático na hora.',
                  ),
                  const SizedBox(height: 16),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resposta simulada',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            level.label,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: level.lights.first,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('$_wind km/h • $_pressure hPa'),
                          Text('Queda no ajuste de pressão: $pressureDrop hPa'),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              for (final indicator in indicators)
                                Semantics(
                                  label: 'LED ${indicator.label}',
                                  value: level.lights.contains(indicator.color)
                                      ? 'aceso'
                                      : 'apagado',
                                  child: ExcludeSemantics(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          level.lights.contains(indicator.color)
                                              ? Icons.circle
                                              : Icons.circle_outlined,
                                          size: 14,
                                          color:
                                              level.lights.contains(
                                                indicator.color,
                                              )
                                              ? indicator.color
                                              : theme.colorScheme.outline,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(indicator.label),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Vento: $_wind km/h',
                    style: theme.textTheme.titleMedium,
                  ),
                  Slider(
                    value: _wind.toDouble(),
                    min: HardwareTelemetryService.minSimWindKmh.toDouble(),
                    max: HardwareTelemetryService.maxSimWindKmh.toDouble(),
                    divisions:
                        HardwareTelemetryService.maxSimWindKmh -
                        HardwareTelemetryService.minSimWindKmh,
                    label: '$_wind km/h',
                    semanticFormatterCallback: (value) =>
                        'Vento: ${value.round()} quilômetros por hora',
                    onChanged: (value) => setState(() => _wind = value.round()),
                  ),
                  Text(
                    'Pressão: $_pressure hPa',
                    style: theme.textTheme.titleMedium,
                  ),
                  Slider(
                    value: _pressure.toDouble(),
                    min: HardwareTelemetryService.minSimPressureHpa.toDouble(),
                    max: HardwareTelemetryService.maxSimPressureHpa.toDouble(),
                    divisions:
                        HardwareTelemetryService.maxSimPressureHpa -
                        HardwareTelemetryService.minSimPressureHpa,
                    label: '$_pressure hPa',
                    semanticFormatterCallback: (value) =>
                        'Pressão: ${value.round()} hectopascais',
                    onChangeStart: (_) => _pressureStart = _pressure,
                    onChanged: (value) =>
                        setState(() => _pressure = value.round()),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Redefinir valores'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
