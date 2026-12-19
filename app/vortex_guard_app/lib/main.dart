import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' as ll;

import 'native/telemetry_native.dart';
import 'services/hardware_telemetry_service.dart';
import 'services/notification_service.dart';
import 'services/monitoring_quality.dart';
import 'services/report_sync_service.dart';
import 'services/tornado_intelligence.dart';
import 'services/tornado_evidence.dart';
import 'services/tornado_simulation.dart';
import 'services/weather_persistence.dart';
import 'services/weather_aggregation.dart';
import 'services/weather_source_service.dart';
import 'services/climate_monitor_service.dart';
import 'services/regional_municipalities.dart';
import 'firebase_options.dart';
import 'map_evidence_panel.dart';

bool _firebaseReady = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _firebaseReady = true;
    } catch (error, stackTrace) {
      debugPrint('Firebase não foi inicializado: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
  if (!kIsWeb) {
    final arguments = Platform.executableArguments;
    final actionIndex = arguments.indexOf('--notification-action');
    if (actionIndex >= 0 && actionIndex + 1 < arguments.length) {
      await NotificationService.publishAction(arguments[actionIndex + 1]);
    }
  }
  try {
    await NotificationService.initialize();
  } catch (error) {
    debugPrint('Notificações desativadas: $error');
  }
  runApp(const VortexGuardApp());
}

class VortexGuardApp extends StatelessWidget {
  const VortexGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VortexGuard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1020),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4F8CFF),
          secondary: Color(0xFF22D3EE),
          surface: Color(0xFF141B33),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
        ),
        useMaterial3: true,
      ),
      home: _firebaseReady ? const AuthGate() : const SplashScreen(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoadingScreen();
        }
        if (snapshot.hasError) {
          return _AuthErrorScreen(error: snapshot.error!);
        }
        return snapshot.data == null
            ? const LoginScreen()
            : const SplashScreen();
      },
    );
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0B1020),
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _AuthErrorScreen extends StatelessWidget {
  const _AuthErrorScreen({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Não foi possível verificar sua conta. '
            'Confira a conexão e tente novamente.\n\n$error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isRegistering = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      if (_isRegistering) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (error) {
      setState(() => _errorMessage = _authErrorMessage(error.code));
    } catch (error) {
      setState(() => _errorMessage = 'Falha inesperada: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(
        () => _errorMessage = 'Informe seu e-mail para recuperar a senha.',
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('E-mail de recuperação enviado.')),
        );
      }
    } on FirebaseAuthException catch (error) {
      setState(() => _errorMessage = _authErrorMessage(error.code));
    }
  }

  String _authErrorMessage(String code) {
    return switch (code) {
      'invalid-email' => 'O e-mail informado é inválido.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'E-mail ou senha incorretos.',
      'email-already-in-use' => 'Este e-mail já está cadastrado.',
      'weak-password' => 'Use uma senha com pelo menos 6 caracteres.',
      'network-request-failed' => 'Sem conexão com a internet.',
      _ => 'Não foi possível concluir a operação ($code).',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.tornado,
                      color: Color(0xFF22D3EE),
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'VORTEXGUARD',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isRegistering
                          ? 'Crie sua conta para acessar a detecção de tornados.'
                          : 'Entre para acessar a detecção experimental de tornados.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade400),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) =>
                          value == null || !value.contains('@')
                          ? 'Informe um e-mail válido'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.length < 6
                          ? 'Use pelo menos 6 caracteres'
                          : null,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isRegistering ? 'Criar conta' : 'Entrar'),
                    ),
                    if (!_isRegistering)
                      TextButton(
                        onPressed: _isLoading ? null : _resetPassword,
                        child: const Text('Esqueci minha senha'),
                      ),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => setState(() {
                              _isRegistering = !_isRegistering;
                              _errorMessage = null;
                            }),
                      child: Text(
                        _isRegistering
                            ? 'Já tenho uma conta'
                            : 'Ainda não tenho uma conta',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== SPLASH SCREEN ====================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: kIsWeb ? 180 : 360),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    Timer(Duration(milliseconds: kIsWeb ? 90 : 260), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: Duration(milliseconds: kIsWeb ? 80 : 200),
            pageBuilder: (_, __, ___) => const DashboardScreen(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D1430), Color(0xFF0B1020), Color(0xFF070B16)],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _scale,
                  child: Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4F8CFF), Color(0xFF22D3EE)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4F8CFF).withValues(alpha: 0.5),
                          blurRadius: 40,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.cyclone,
                      color: Colors.white,
                      size: 64,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  "VORTEXGUARD",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "PRO  •  DETECÇÃO EXPERIMENTAL DE TORNADOS",
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 3,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 40),
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF22D3EE),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  double temperature = 24.5;
  double humidity = 65.0;
  double pressure = 1013.2;
  double windSpeed = 12.0;
  double rainRate = 0.0;
  double gustSpeed = 14.0;
  double dewPoint = 17.0;
  double cape = 0.0;
  double upperWindSpeed = 0.0;
  double windDirection = 0.0;
  double upperWindDirection = 0.0;
  double verticalShear = 0.0;
  bool hasPhysicalInputs = false;

  bool isStormActive = false;
  int alertLevel = 0; // 0: normal, 1: atenção, 2: severo, 3: máximo
  Timer? _simTimer;
  Timer? _apiTimer;
  Timer? _circuitSimTimer;
  bool _circuitSimulatorActive = false;
  int _simWindKmh = 85;
  int _simPressureHpa = 970;
  Timer? _officialAlertTimer;
  DateTime _now = DateTime.now();

  // ---- Modo de dados: simulação ou API real (Open-Meteo, sem API key) ----
  bool useRealApi = true;
  String city = "São Paulo";
  String apiStatus = "CONECTANDO...";
  bool apiLoading = false;
  int _weatherRequestId = 0;
  DateTime? lastWeatherUpdate;
  bool hasLiveWeatherData = false;
  bool isFallbackWeatherSource = false;
  static const _maxWeatherDataAge = Duration(minutes: 10);
  String weatherDataSource = "Nenhuma fonte confirmada";
  MonitoringQuality monitoringQuality = const MonitoringQuality(
    score: 0,
    level: MonitoringQualityLevel.unavailable,
    label: 'SEM LEITURA',
    detail: 'Nenhuma observação meteorológica confirmada está disponível.',
  );
  String pressureReference = "superfície";
  String comparisonSource = "";
  String comparisonStatus = "SEM COMPARAÇÃO";
  String ecowittGatewayHost = "";
  bool useLocalStationWhenAvailable = true;
  String regionScope = "LOCALIZAÇÃO PENDENTE";
  List<_OfficialAlert> officialAlerts = [];
  bool officialAlertsLoading = false;
  bool officialAlertsUnavailable = true;
  int _officialAlertRequestId = 0;
  NotificationPreferences _notificationPreferences =
      const NotificationPreferences();
  // ---- Localização GPS real ----
  double? latitude;
  double? longitude;
  int _locationRequestId = 0;
  String locationName = "";
  double? deviceLatitude;
  double? deviceLongitude;
  String deviceLocationName = "";
  bool gpsLoading = false;

  // ---- Índice de ambiente de tempestade severa ----
  double severeStormRisk = 0.0; // 0 a 100
  double pressureTrend3h = 0.0; // variação de pressão (hPa) na janela
  bool hasPressureTrend = false;
  final List<_PressureSample> _pressureSamples = [];

  // ---- Probabilidade estimada de tornado ----
  double rotationPotential = 0.0; // 0 a 100
  String gustRange = "—"; // faixa de rajada em km/h

  // Histórico para os gráficos (últimas 40 amostras)
  final List<double> _windHistory = [];
  final List<double> _rainHistory = [];
  final List<double> _temperatureHistory = [];
  final List<double> _pressureHistory = [];
  static const int _maxHistory = 40;
  final WeatherPersistence _weatherPersistence = WeatherPersistence();
  final ReportSyncService _reportSyncService = ReportSyncService();
  final HardwareTelemetryService _hardwareTelemetryService =
      HardwareTelemetryService();
  StreamSubscription<HardwareTelemetry>? _hardwareTelemetrySubscription;
  HardwareTelemetry? hardwareTelemetry;
  String hardwareConnectionStatus = 'Gateway MQTT aguardando';
  final WeatherSourceService _weatherSources = const WeatherSourceService();
  bool _isSigningOut = false;
  List<WeatherHistoryEntry> _localWeatherProfile = [];
  List<WeatherReport> _weatherReports = [];
  final List<ClimateSample> _climateSamples24h = [];
  ReportSyncSettings _reportSyncSettings = const ReportSyncSettings(
    endpoint: '',
    token: '',
  );
  String reportSyncStatus = 'Sincronização online não configurada';
  double atmosphericAnomaly = 0;
  double localProfileDeviation = 0;
  String anomalySummary = 'Aguardando histórico local';
  String safetyAction = 'Monitoramento normal';
  final List<TornadoSignalSample> _tornadoSamples = [];
  TornadoAssessment _tornadoAssessment = TornadoIntelligence.assess(
    environmentalPotential: 0,
    severeStormRisk: 0,
    gustSpeed: 0,
    hasPhysicalInputs: false,
    comparisonStatus: 'SEM COMPARAÇÃO',
    officialTornadoAlert: false,
    samples: const [],
  );
  TornadoEvidenceAssessment _tornadoEvidence = const TornadoEvidenceAssessment(
    score: 0,
    level: 'SEM CONFIRMAÇÃO',
    summary: 'Os dados atuais não constituem evidência suficiente para reconhecer tornado.',
  );

  late final AnimationController _pulseController;
  late final AnimationController _spinController;
  late final AnimationController _entryController;

  @override
  void initState() {
    super.initState();
    NotificationService.actionNotifier.addListener(_onNotificationAction);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    // Motor de simulação em tempo real (atualiza a cada 1 segundo)
    _simTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!useRealApi) {
        _updatePhysics();
      } else if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    // Polling da API real a cada 3 minutos
    _apiTimer = Timer.periodic(const Duration(minutes: 3), (timer) {
      if (useRealApi) _fetchRealWeather();
    });
    _officialAlertTimer = Timer.periodic(const Duration(minutes: 10), (timer) {
      if (useRealApi) _fetchOfficialAlerts();
    });
    _hardwareTelemetrySubscription = _hardwareTelemetryService.telemetry.listen(
      _applyHardwareTelemetry,
    );
    unawaited(_connectHardwareTelemetry());
    _initializeDashboard();
  }

  @override
  void dispose() {
    NotificationService.actionNotifier.removeListener(_onNotificationAction);
    _simTimer?.cancel();
    _apiTimer?.cancel();
    _officialAlertTimer?.cancel();
    _circuitSimTimer?.cancel();
    _hardwareTelemetrySubscription?.cancel();
    _hardwareTelemetryService.dispose();
    _reportSyncService.dispose();
    _pulseController.dispose();
    _spinController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _connectHardwareTelemetry() async {
    final connected = await _hardwareTelemetryService.connect();
    if (!mounted) return;
    setState(() {
      hardwareConnectionStatus = connected
          ? 'Gateway MQTT conectado'
          : 'Gateway MQTT indisponível';
    });
  }

  void _applyHardwareTelemetry(HardwareTelemetry telemetry) {
    if (!mounted) return;
    if (!useRealApi) {
      // Modo SIMULAÇÃO: o cenário do app é a fonte dos dados e é enviado ao
      // Proteus; a telemetria só mostra como o circuito respondeu, sem
      // sobrescrever o cenário.
      setState(() {
        hardwareTelemetry = telemetry;
        hardwareConnectionStatus = telemetry.source == 'RXD'
            ? 'Proteus recebendo o cenário do app'
            : 'VortexGuard RXD conectado';
      });
      return;
    }
    setState(() {
      hardwareTelemetry = telemetry;
      hardwareConnectionStatus = 'VortexGuard RXD conectado';
      windSpeed = telemetry.windKmh;
      gustSpeed = telemetry.windKmh;
      pressure = telemetry.pressureHpa;
      pressureTrend3h = -telemetry.pressureDropHpa;
      hasPressureTrend = telemetry.pressureDropHpa > 0;
      hasPhysicalInputs = true;
      hasLiveWeatherData = true;
      lastWeatherUpdate = telemetry.receivedAt;
      weatherDataSource = 'VortexGuard RXD (${telemetry.source})';
      severeStormRisk = telemetry.confidence.toDouble();
      rotationPotential = telemetry.alert == 'TORNADO'
          ? telemetry.confidence.toDouble()
          : 0;
      alertLevel = switch (telemetry.alert) {
        'EMERGENCIA' => 3,
        'TORNADO' => 3,
        'PERIGO' => 2,
        'PREVISAO' || 'ATENCAO' => 1,
        _ => 0,
      };
      safetyAction = _getSafetyAction();
      apiStatus = 'TELEMETRIA LOCAL RECEBIDA';
      _updateMonitoringQuality();
    });
    unawaited(_persistWeatherState());
  }

  Future<void> _initializeDashboard() async {
    await _weatherPersistence.pruneOlderThan();
    await _restorePersistedWeather();
    await _restoreLocalIntelligence();
    final notificationPreferences = await NotificationService.loadPreferences();
    _reportSyncSettings = await _reportSyncService.loadSettings();
    if (_reportSyncSettings.isConfigured) {
      unawaited(_syncReports());
    }
    if (!mounted) return;
    _notificationPreferences = notificationPreferences;
    if (useRealApi) {
      _fetchRealWeather();
      _fetchOfficialAlerts();
    }
    if (!kIsWeb) _getLocation();
    final pendingAction = await NotificationService.consumePendingAction();
    if (pendingAction != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationAction(pendingAction);
      });
    }
  }

  void _onNotificationAction() {
    final action = NotificationService.takeAction();
    if (action != null && mounted) _handleNotificationAction(action);
  }

  void _handleNotificationAction(String action) {
    switch (action) {
      case 'open_radar':
        _openRadarScreen();
      case 'open_emergency':
        _openEmergencyScreen();
    }
  }

  Future<void> _restoreLocalIntelligence() async {
    final reports = await _weatherPersistence.loadReports();
    final history = await _weatherPersistence.loadHistory(
      from: DateTime.now().subtract(const Duration(days: 7)),
    );
    if (!mounted) return;
    setState(() {
      _weatherReports = reports.reversed.take(20).toList(growable: false);
      _localWeatherProfile = history;
      _climateSamples24h
        ..clear()
        ..addAll(
          history
              .where(
                (entry) =>
                    DateTime.now().difference(entry.timestamp) <=
                    ClimateMonitorService.window,
              )
              .map(
                (entry) => ClimateSample(
                  timestamp: entry.timestamp,
                  temperature: entry.temperature,
                  humidity: entry.humidity,
                  pressure: entry.pressure,
                  windSpeed: entry.windSpeed,
                  gustSpeed: entry.gustSpeed,
                  rainRate: entry.rainRate,
                ),
              ),
        );
      _recalculateLocalIntelligence();
    });
  }

  Future<void> _restorePersistedWeather() async {
    final state = await _weatherPersistence.load();
    if (!mounted || state == null || hasLiveWeatherData) return;

    final updateTimestamp = DateTime.tryParse(
      state['lastWeatherUpdate'] as String? ?? '',
    );
    final restoredTemperature = _storedDouble(state, 'temperature');
    final restoredHumidity = _storedDouble(state, 'humidity');
    final restoredPressure = _storedDouble(state, 'pressure');
    final restoredWindSpeed = _storedDouble(state, 'windSpeed');
    final restoredRainRate = _storedDouble(state, 'rainRate');
    final restoredGustSpeed = _storedDouble(state, 'gustSpeed');
    if (updateTimestamp == null ||
        restoredTemperature == null ||
        restoredHumidity == null ||
        restoredPressure == null ||
        restoredWindSpeed == null ||
        restoredRainRate == null ||
        restoredGustSpeed == null) {
      return;
    }

    setState(() {
      temperature = restoredTemperature;
      humidity = restoredHumidity;
      pressure = restoredPressure;
      windSpeed = restoredWindSpeed;
      rainRate = restoredRainRate;
      gustSpeed = restoredGustSpeed;
      dewPoint =
          _storedDouble(state, 'dewPoint') ??
          _calcDewPoint(temperature, humidity);
      cape = _storedDouble(state, 'cape') ?? 0;
      upperWindSpeed = _storedDouble(state, 'upperWindSpeed') ?? 0;
      windDirection = _storedDouble(state, 'windDirection') ?? 0;
      upperWindDirection = _storedDouble(state, 'upperWindDirection') ?? 0;
      verticalShear = _storedDouble(state, 'verticalShear') ?? 0;
      severeStormRisk = _storedDouble(state, 'severeStormRisk') ?? 0;
      rotationPotential = _storedDouble(state, 'rotationPotential') ?? 0;
      pressureTrend3h = _storedDouble(state, 'pressureTrend3h') ?? 0;
      hasPressureTrend = state['hasPressureTrend'] == true;
      hasPhysicalInputs = state['hasPhysicalInputs'] == true;
      hasLiveWeatherData = true;
      lastWeatherUpdate = updateTimestamp;
      weatherDataSource =
          state['weatherDataSource'] as String? ?? 'Leitura local restaurada';
      pressureReference = state['pressureReference'] as String? ?? 'superfície';
      comparisonSource = state['comparisonSource'] as String? ?? '';
      comparisonStatus =
          state['comparisonStatus'] as String? ?? 'SEM COMPARAÇÃO';
      ecowittGatewayHost = state['ecowittGatewayHost'] as String? ?? '';
      useLocalStationWhenAvailable =
          state['useLocalStationWhenAvailable'] as bool? ?? true;
      isFallbackWeatherSource =
          state['isFallbackWeatherSource'] == true ||
          weatherDataSource.contains('alternativa');
      apiStatus = 'LEITURA LOCAL RESTAURADA';
      city = state['city'] as String? ?? city;
      locationName = state['locationName'] as String? ?? '';
      deviceLocationName = state['deviceLocationName'] as String? ?? '';
      deviceLatitude = _storedDouble(state, 'deviceLatitude');
      deviceLongitude = _storedDouble(state, 'deviceLongitude');
      regionScope = state['regionScope'] as String? ?? regionScope;
      latitude = _storedDouble(state, 'latitude');
      longitude = _storedDouble(state, 'longitude');
      _restoreHistory(state['windHistory'], _windHistory);
      _restoreHistory(state['rainHistory'], _rainHistory);
      _restoreHistory(state['temperatureHistory'], _temperatureHistory);
      _restoreHistory(state['pressureHistory'], _pressureHistory);
      _restorePressureSamples(state['pressureSamples']);
    });
  }

  double? _storedDouble(Map<String, dynamic> state, String key) {
    final value = state[key];
    return value is num ? value.toDouble() : null;
  }

  void _restoreHistory(dynamic values, List<double> target) {
    if (values is! List) return;
    target
      ..clear()
      ..addAll(
        values
            .whereType<num>()
            .map((value) => value.toDouble())
            .take(_maxHistory),
      );
  }

  void _restorePressureSamples(dynamic values) {
    if (values is! List) return;
    _pressureSamples
      ..clear()
      ..addAll(
        values.whereType<Map>().map((sample) {
          final time = DateTime.tryParse(sample['time'] as String? ?? '');
          final value = sample['value'];
          if (time == null || value is! num) return null;
          return _PressureSample(time, value.toDouble());
        }).whereType<_PressureSample>(),
      );
  }

  Future<void> _persistWeatherState() {
    return _weatherPersistence.save({
      'lastWeatherUpdate': lastWeatherUpdate?.toIso8601String(),
      'weatherDataSource': weatherDataSource,
      'pressureReference': pressureReference,
      'comparisonSource': comparisonSource,
      'comparisonStatus': comparisonStatus,
      'ecowittGatewayHost': ecowittGatewayHost,
      'useLocalStationWhenAvailable': useLocalStationWhenAvailable,
      'isFallbackWeatherSource': isFallbackWeatherSource,
      'city': city,
      'locationName': locationName,
      'deviceLocationName': deviceLocationName,
      'deviceLatitude': deviceLatitude,
      'deviceLongitude': deviceLongitude,
      'regionScope': regionScope,
      'latitude': latitude,
      'longitude': longitude,
      'temperature': temperature,
      'humidity': humidity,
      'pressure': pressure,
      'windSpeed': windSpeed,
      'rainRate': rainRate,
      'gustSpeed': gustSpeed,
      'dewPoint': dewPoint,
      'cape': cape,
      'upperWindSpeed': upperWindSpeed,
      'windDirection': windDirection,
      'upperWindDirection': upperWindDirection,
      'verticalShear': verticalShear,
      'severeStormRisk': severeStormRisk,
      'rotationPotential': rotationPotential,
      'pressureTrend3h': pressureTrend3h,
      'hasPressureTrend': hasPressureTrend,
      'hasPhysicalInputs': hasPhysicalInputs,
      'windHistory': _windHistory,
      'rainHistory': _rainHistory,
      'temperatureHistory': _temperatureHistory,
      'pressureHistory': _pressureHistory,
      'pressureSamples': _pressureSamples
          .map(
            (sample) => {
              'time': sample.time.toIso8601String(),
              'value': sample.value,
            },
          )
          .toList(),
    });
  }

  Future<void> _recordWeatherHistory() async {
    final entry = WeatherHistoryEntry(
      timestamp: lastWeatherUpdate ?? DateTime.now(),
      source: weatherDataSource,
      location: locationName.isNotEmpty ? locationName : city,
      latitude: latitude,
      longitude: longitude,
      temperature: temperature,
      humidity: humidity,
      pressure: pressure,
      windSpeed: windSpeed,
      gustSpeed: gustSpeed,
      windDirection: windDirection,
      rainRate: rainRate,
      dewPoint: dewPoint,
      cape: cape,
      upperWindSpeed: upperWindSpeed,
      upperWindDirection: upperWindDirection,
      verticalShear: verticalShear,
      pressureTrend3h: pressureTrend3h,
      severeStormRisk: severeStormRisk,
      rotationPotential: rotationPotential,
      alertLevel: alertLevel,
      hasPhysicalInputs: hasPhysicalInputs,
    );
    await _weatherPersistence.appendHistory(entry);
    if (!mounted) return;
    _localWeatherProfile = [
      ..._localWeatherProfile,
      entry,
    ].toList(growable: false);
    if (_localWeatherProfile.length > 300) {
      _localWeatherProfile = _localWeatherProfile.sublist(
        _localWeatherProfile.length - 300,
      );
    }
    setState(_recalculateLocalIntelligence);
  }

  // ================= GPS REAL ================= //

  Future<void> _getLocation() async {
    if (!mounted) return;
    final requestId = ++_locationRequestId;
    if (kIsWeb) {
      setState(() {
        gpsLoading = false;
      });
      return;
    }
    setState(() => gpsLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted || requestId != _locationRequestId) return;
      if (!serviceEnabled) {
        setState(() => gpsLoading = false);
        _fetchRealWeather(); // fallback: cidade padrão
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted || requestId != _locationRequestId) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => gpsLoading = false);
        _fetchRealWeather(); // fallback: cidade padrão
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted || requestId != _locationRequestId) return;
      setState(() {
        deviceLatitude = pos.latitude;
        deviceLongitude = pos.longitude;
        deviceLocationName = 'Localizando...';
        gpsLoading = false;
      });
      final place = await _reverseGeocode(pos.latitude, pos.longitude);
      if (!mounted || requestId != _locationRequestId) return;
      setState(() {
        deviceLocationName =
            place ??
            '${pos.latitude.toStringAsFixed(4)}, '
                '${pos.longitude.toStringAsFixed(4)}';
      });
    } catch (_) {
      if (!mounted || requestId != _locationRequestId) return;
      setState(() {
        apiStatus = "FALHA NO GPS";
        gpsLoading = false;
      });
    }
  }

  Future<String?> _reverseGeocode(double latitude, double longitude) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'zoom': '10',
      'addressdetails': '1',
    });
    try {
      final response = await http
          .get(uri, headers: const {'User-Agent': 'VortexGuard/1.0'})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final payload = jsonDecode(response.body);
      final address = payload is Map<String, dynamic>
          ? payload['address']
          : null;
      if (address is! Map<String, dynamic>) return null;
      final city =
          address['city'] ??
          address['town'] ??
          address['municipality'] ??
          address['village'];
      final state = address['state'];
      if (city is! String || city.isEmpty) return null;
      return state is String && state.isNotEmpty ? '$city, $state' : city;
    } catch (_) {
      return null;
    }
  }

  Future<void> _useDeviceLocationAsMonitor() async {
    if (deviceLatitude == null || deviceLongitude == null) {
      await _getLocation();
    }
    if (!mounted || deviceLatitude == null || deviceLongitude == null) return;
    setState(() {
      ++_weatherRequestId;
      ++_officialAlertRequestId;
      officialAlerts = [];
      officialAlertsUnavailable = true;
      hasLiveWeatherData = false;
      lastWeatherUpdate = null;
      latitude = deviceLatitude!;
      longitude = deviceLongitude!;
      if (deviceLocationName.isNotEmpty &&
          deviceLocationName != 'Localizando...') {
        locationName = deviceLocationName;
        city = deviceLocationName.split(',').first.trim();
      }
      apiStatus =
          'MONITORANDO • ${locationName.isNotEmpty ? locationName : city}';
    });
    await _persistWeatherState();
    await _fetchRealWeather();
    await _fetchOfficialAlerts();
  }

  // ================= API REAL (Open-Meteo — gratuita, sem chave) ================= //

  Future<void> _fetchRealWeather() async {
    if (!useRealApi || !mounted) return;
    final requestId = ++_weatherRequestId;
    setState(() => apiLoading = true);
    try {
      double lat = latitude ?? -23.55;
      double lon = longitude ?? -46.63;
      var resolvedName = locationName;

      // Sem GPS: geocodifica a cidade digitada
      if (latitude == null) {
        final result = await _geocodeCity(city);
        if (!mounted || !useRealApi || requestId != _weatherRequestId) return;
        lat = result.$1;
        lon = result.$2;
        resolvedName = result.$3;
      }

      final result = await _weatherSources.fetch(latitude: lat, longitude: lon);
      if (mounted && useRealApi && requestId == _weatherRequestId) {
        final reading = result.reading;
        setState(() {
          if (pressureReference != result.pressureReference) {
            _pressureSamples.clear();
            pressureTrend3h = 0;
            hasPressureTrend = false;
          }

          locationName = resolvedName;
          hasLiveWeatherData = true;
          weatherDataSource = result.source;
          pressureReference = result.pressureReference;
          comparisonSource = result.comparisonSource ?? '';
          comparisonStatus = result.comparisonStatus;
          isFallbackWeatherSource = result.isFallback;
          temperature = reading.temperature;
          humidity = reading.humidity;
          pressure = reading.pressure;
          windSpeed = reading.windSpeed;
          gustSpeed = reading.gustSpeed;
          windDirection = reading.windDirection;
          rainRate = reading.rainRate;
          cape = reading.cape;
          upperWindSpeed = reading.upperWindSpeed;
          upperWindDirection = reading.upperWindDirection;
          verticalShear = _calculateVerticalShear(
            windSpeed,
            windDirection,
            upperWindSpeed,
            upperWindDirection,
          );
          hasPhysicalInputs = result.hasPhysicalInputs;
          dewPoint = _calcDewPoint(temperature, humidity);
          apiStatus =
              "MONITORANDO • ${locationName.isNotEmpty ? locationName : city}";
          lastWeatherUpdate = DateTime.now();
          final selectedState = locationName.split(',').map((part) => part.trim()).toList();
          regionScope = selectedState.length == 3 &&
                  RegionalMunicipality.states.values.contains(selectedState[1])
              ? 'BRASIL • ${selectedState[1].toUpperCase()}'
              : _getRegionalScope(lat, lon);
          apiLoading = false;
          _afterDataUpdate();
        });
        unawaited(_persistWeatherState());
        unawaited(_recordWeatherHistory());
      }
    } catch (_) {
      if (!mounted || !useRealApi || requestId != _weatherRequestId) return;
      _applyOfflineWeather("SEM INTERNET");
    }
  }

  Future<(double, double, String)> _geocodeCity(String query) async {
    final regional = RegionalMunicipality.qualifiedPlace(query);
    final geoUri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': regional != null
          ? '${regional.$1}, ${RegionalMunicipality.states[regional.$2]}'
          : query.trim(),
      'count': regional != null ? '100' : '1',
      'language': 'pt',
      if (regional != null) 'countryCode': 'BR',
    });
    final response = await http
        .get(geoUri)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw StateError('Serviço de localização indisponível');
    }
    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic> || payload['results'] is! List) {
      throw const FormatException('Resposta de localização inválida');
    }
    final results = payload['results'] as List;
    if (regional != null) {
      return RegionalMunicipality.resolveGeocode(results, query);
    }
    if (results.isEmpty || results.first is! Map<String, dynamic>) {
      throw StateError('Cidade ou localidade não encontrada');
    }
    final result = results.first as Map<String, dynamic>;
    final latitude = result['latitude'];
    final longitude = result['longitude'];
    if (latitude is! num || longitude is! num) {
      throw const FormatException('Coordenadas da localidade inválidas');
    }
    final name = result['name'] as String? ?? query.trim();
    final country = result['country'] as String?;
    final displayName = country == null ? name : '$name, $country';
    return (latitude.toDouble(), longitude.toDouble(), displayName);
  }

  Future<void> _fetchOfficialAlerts() async {
    if (!useRealApi || !mounted) return;
    final requestId = ++_officialAlertRequestId;
    final monitoredCity = city;
    final monitoredName = locationName;
    setState(() {
      officialAlertsLoading = true;
      officialAlertsUnavailable = true;
    });
    try {
      final response = await http
          .get(Uri.parse("https://apiprevmet3.inmet.gov.br/avisos/ativos"))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw StateError("INMET indisponível");
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final entries = payload['hoje'];
      if (entries is! List) {
        throw const FormatException('Lista de avisos oficiais indisponível');
      }
      final parsedAlerts = entries
          .whereType<Map<String, dynamic>>()
          .map(_OfficialAlert.fromJson)
          .whereType<_OfficialAlert>()
          .toList();
      final locationTerms = {
        _normalizePlace(monitoredCity.split(',').first),
        if (monitoredName.isNotEmpty)
          _normalizePlace(monitoredName.split(',').first),
      };
      var associationUnavailable = parsedAlerts.length != entries.length;
      final regional = RegionalMunicipality.qualifiedPlace(monitoredCity);
      final alerts = <_OfficialAlert>[];
      for (final alert in parsedAlerts) {
        final matches = regional == null
            ? locationTerms.any(
                (term) => term.isNotEmpty && alert.municipalities.contains(term),
              )
            : RegionalMunicipality.matchesOfficialMunicipality(
                monitoredCity,
                alert.municipalities,
              );
        if (matches == null) associationUnavailable = true;
        if (matches == true && alerts.length < 6) alerts.add(alert);
      }
      if (!mounted || !useRealApi || requestId != _officialAlertRequestId ||
          monitoredCity != city) return;
      setState(() {
        officialAlerts = alerts;
        officialAlertsLoading = false;
        officialAlertsUnavailable = associationUnavailable;
        _updateMonitoringQuality();
        _tornadoAssessment = TornadoIntelligence.assess(
          environmentalPotential: rotationPotential,
          severeStormRisk: severeStormRisk,
          gustSpeed: gustSpeed,
          hasPhysicalInputs: hasPhysicalInputs,
          comparisonStatus: comparisonStatus,
          officialTornadoAlert: _hasOfficialTornadoAlert,
          samples: _tornadoSamples,
        );
        final sensorAgreement = comparisonStatus == 'CONCORDANTES'
            ? 85.0
            : comparisonStatus == 'PARCIALMENTE CONCORDANTES'
            ? 55.0
            : comparisonStatus == 'DIVERGENTES'
            ? 20.0
            : 0.0;
        final nowForEvidence = DateTime.now();
        final communityConfirmation = _weatherReports
            .where(
              (report) =>
                  nowForEvidence.difference(report.timestamp).inHours <= 24 &&
                  report.type.toLowerCase().contains('tornado'),
            )
            .length
            .clamp(0, 3)
            .toDouble();
        _tornadoEvidence = TornadoEvidenceService.assess(
          TornadoEvidenceInput(
            dopplerRotation: 0,
            debrisSignature: 0,
            satelliteSeverity: cape >= 1500 ? 55 : 20,
            lightningActivity: atmosphericAnomaly.clamp(0, 100).toDouble(),
            sensorAgreement: sensorAgreement,
            communityConfirmation: communityConfirmation * 25,
          ),
        );
      });
      unawaited(
        _weatherPersistence.appendAlertSnapshot(
          timestamp: DateTime.now(),
          location: locationName.isNotEmpty ? locationName : city,
          alerts: alerts
              .map(
                (alert) => {
                  'description': alert.description,
                  'severity': alert.severity,
                  'municipalities': alert.municipalities,
                  'validUntil': alert.validUntil,
                },
              )
              .toList(),
        ),
      );
      for (final alert in alerts) {
        unawaited(
          NotificationService.notifyOfficialAlert(
            description: alert.description,
            severity: alert.severity,
            municipalities: alert.municipalities,
            validUntil: alert.validUntil,
            source: 'INMET',
            dataTimestamp: DateTime.now(),
          ),
        );
      }
    } catch (_) {
      if (!mounted || !useRealApi || requestId != _officialAlertRequestId ||
          monitoredCity != city) return;
      setState(() {
        officialAlertsLoading = false;
        officialAlertsUnavailable = true;
        _updateMonitoringQuality();
      });
    }
  }

  void _applyOfflineWeather(String reason) {
    if (!mounted || !useRealApi) return;
    setState(() {
      hasPhysicalInputs = false;
      hasPressureTrend = false;
      regionScope = "SEM LOCALIZAÇÃO REGIONAL";
      apiStatus = hasLiveWeatherData
          ? "SEM CONEXÃO • $reason • ÚLTIMA LEITURA PRESERVADA"
          : "SEM DADOS • $reason";
      apiLoading = false;
      pressureTrend3h = 0;
      severeStormRisk = 0;
      rotationPotential = 0;
      gustRange = "—";
      alertLevel = 0;
      _updateMonitoringQuality();
    });
  }

  void _updateMonitoringQuality() {
    monitoringQuality = MonitoringQuality.evaluate(
      dataTimestamp: lastWeatherUpdate,
      isFallback: isFallbackWeatherSource,
      hasPhysicalInputs: hasPhysicalInputs,
      comparisonStatus: comparisonStatus,
      officialAlertsUnavailable: officialAlertsUnavailable,
    );
  }

  double _calculateVerticalShear(
    double surfaceSpeed,
    double surfaceDirection,
    double upperSpeed,
    double upperDirection,
  ) {
    if (upperSpeed <= 0) return 0.0;
    final surfaceAngle = surfaceDirection * pi / 180;
    final upperAngle = upperDirection * pi / 180;
    final surfaceU = surfaceSpeed * sin(surfaceAngle);
    final surfaceV = surfaceSpeed * cos(surfaceAngle);
    final upperU = upperSpeed * sin(upperAngle);
    final upperV = upperSpeed * cos(upperAngle);
    return sqrt(pow(upperU - surfaceU, 2) + pow(upperV - surfaceV, 2));
  }

  String _normalizePlace(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('à', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c')
        .trim();
  }

  String _getRegionalScope(double lat, double lon) {
    final isSouthernBrazil =
        lat >= -34.0 && lat <= -22.0 && lon >= -58.0 && lon <= -48.0;
    return isSouthernBrazil
        ? "SUL DO BRASIL (PR, SC, RS)"
        : "FORA DO ESCOPO DO SUL";
  }

  // ================= AMBIENTE DE TEMPESTADE SEVERA =================

  /// Ponto de orvalho pela fórmula de Magnus.
  double _calcDewPoint(double t, double rh) {
    final a = 17.27, b = 237.7;
    final alpha = ((a * t) / (b + t)) + log(rh.clamp(1, 100) / 100);
    return (b * alpha) / (a - alpha);
  }

  /// Registra amostra de pressão e calcula tendência na janela (~3h).
  void _trackPressure() {
    _pressureSamples.add(_PressureSample(DateTime.now(), pressure));
    final cutoff = DateTime.now().subtract(const Duration(hours: 3));
    _pressureSamples.removeWhere((s) => s.time.isBefore(cutoff));
    if (_pressureSamples.length >= 2 &&
        _pressureSamples.last.time.difference(_pressureSamples.first.time) >=
            const Duration(hours: 3)) {
      pressureTrend3h = pressure - _pressureSamples.first.value;
      hasPressureTrend = true;
    } else {
      pressureTrend3h = 0;
      hasPressureTrend = false;
    }
  }

  /// Índice de ambiente de tempestade severa (0-100) baseado em variáveis físicas:
  /// queda de pressão, saturação (spread T/Td), fator de rajada (cisalhamento),
  /// instabilidade (temp + umidade) e precipitação intensa.
  double _computeSevereStormRisk() {
    return TelemetryNative.instance.computeSevereStormRisk(
      pressureTrend3h: pressureTrend3h,
      temperature: temperature,
      dewPoint: dewPoint,
      verticalShear: verticalShear,
      cape: cape,
      humidity: humidity,
      windDirection: windDirection,
      upperWindDirection: upperWindDirection,
      rainRate: rainRate,
    );
  }

  String _getSevereStormLabel() {
    if (!hasPhysicalInputs) return "DADOS FÍSICOS INSUFICIENTES";
    if (severeStormRisk >= 75) return "AMBIENTE MUITO INSTÁVEL";
    if (severeStormRisk >= 50) return "AMBIENTE INSTÁVEL E ORGANIZADO";
    if (severeStormRisk >= 25) return "INSTABILIDADE MODERADA";
    return "SEM SINAL SUFICIENTE";
  }

  Color _getSevereStormColor() {
    if (severeStormRisk >= 75) return Colors.red;
    if (severeStormRisk >= 50) return Colors.orange;
    if (severeStormRisk >= 25) return Colors.amber;
    return Colors.green;
  }

  // ================= ESTIMATIVA DE TORNADO ================= //

  /// Estimativa de ambiente favorável a tornado (0-100).
  double _computeRotationPotential() {
    if (!hasPhysicalInputs) return 0;
    if (severeStormRisk < 30) return severeStormRisk * 0.4;
    double risk = severeStormRisk * 0.65;
    final spread = temperature - dewPoint;
    final directionChange = _directionDifference(
      windDirection,
      upperWindDirection,
    );
    if (verticalShear > 25 && spread < 2.5) risk += 18;
    if (cape >= 1500) risk += 10;
    if (directionChange > 45) risk += 8;
    if (pressureTrend3h <= -5 && humidity > 88) risk += 12;
    return risk.clamp(0, 99);
  }

  /// Faixa de rajada observada. A escala EF depende de danos, não apenas do vento.
  String _computeGustRange() {
    final w = gustSpeed;
    if (rotationPotential < 40 || w < 105) return "—";
    if (w < 138) return "105-137";
    if (w < 178) return "138-177";
    if (w < 218) return "178-217";
    if (w < 267) return "218-266";
    if (w < 323) return "267-322";
    return "323+";
  }

  String _getEstimatedTornadoCategory() {
    if (!hasPhysicalInputs || rotationPotential < 40 || gustSpeed < 105) {
      return "SEM CATEGORIA";
    }
    if (gustSpeed < 138) return "EF0 • ESTIMADA";
    if (gustSpeed < 178) return "EF1 • ESTIMADA";
    if (gustSpeed < 218) return "EF2 • ESTIMADA";
    if (gustSpeed < 267) return "EF3 • ESTIMADA";
    if (gustSpeed < 323) return "EF4 • ESTIMADA";
    return "EF5 • ESTIMADA";
  }

  String _getRotationLabel() {
    if (!hasPhysicalInputs) return "DADOS FÍSICOS INSUFICIENTES";
    if (rotationPotential >= 75) return "AMBIENTE MUITO FAVORÁVEL";
    if (rotationPotential >= 50) return "AMBIENTE FAVORÁVEL";
    if (rotationPotential >= 25) return "SINAIS AMBIENTAIS PRESENTES";
    return "AMBIENTE POUCO FAVORÁVEL";
  }

  Color _getRotationColor() {
    if (rotationPotential >= 75) return const Color(0xFFFF1744);
    if (rotationPotential >= 50) return Colors.deepOrange;
    if (rotationPotential >= 25) return Colors.amber;
    return Colors.green;
  }

  Color get _tornadoEvidenceColor {
    if (_tornadoEvidence.level.contains('PROVÁVEL') ||
        _tornadoEvidence.score >= 75) {
      return Colors.redAccent;
    }
    if (_tornadoEvidence.level == 'RISCO ELEVADO') {
      return Colors.orangeAccent;
    }
    if (_tornadoEvidence.level == 'VIGILÂNCIA') {
      return Colors.amber;
    }
    return Colors.greenAccent;
  }

  String _getIndicativeTornadoProbability() {
    if (!hasPhysicalInputs) return 'NÃO CALCULÁVEL';
    if (_tornadoAssessment.state == 'CONFIRMAÇÃO EM ANÁLISE') {
      return 'EVIDÊNCIA SEVERA • CONFIRMAÇÃO NECESSÁRIA';
    }
    if (_tornadoAssessment.state == 'ALERTA OFICIAL') {
      return 'ALERTA OFICIAL • SIGA AS AUTORIDADES';
    }
    if (rotationPotential >= 75) return 'ALTO INDICATIVO • 75-99% do índice';
    if (rotationPotential >= 50) return 'MODERADO A ALTO • 50-74% do índice';
    if (rotationPotential >= 25) return 'BAIXO A MODERADO • 25-49% do índice';
    return 'BAIXO INDICATIVO • 0-24% do índice';
  }

  /// Chamado após qualquer atualização de dados (sim ou API).
  void _afterDataUpdate() {
    _trackPressure();
    severeStormRisk = _computeSevereStormRisk();
    rotationPotential = _computeRotationPotential();
    gustRange = _computeGustRange();
    final now = DateTime.now();
    _climateSamples24h.add(
      ClimateSample(
        timestamp: now,
        temperature: temperature,
        humidity: humidity,
        pressure: pressure,
        windSpeed: windSpeed,
        gustSpeed: gustSpeed,
        rainRate: rainRate,
      ),
    );
    final retainedSamples = ClimateMonitorService.prune(
      _climateSamples24h,
      now,
    );
    _climateSamples24h
      ..clear()
      ..addAll(retainedSamples);
    _tornadoSamples.add(
      TornadoSignalSample(
        timestamp: now,
        environmentalPotential: rotationPotential,
        severeStormRisk: severeStormRisk,
        gustSpeed: gustSpeed,
      ),
    );
    _tornadoSamples.removeWhere(
      (sample) =>
          now.difference(sample.timestamp) > const Duration(minutes: 30),
    );
    _tornadoAssessment = TornadoIntelligence.assess(
      environmentalPotential: rotationPotential,
      severeStormRisk: severeStormRisk,
      gustSpeed: gustSpeed,
      hasPhysicalInputs: hasPhysicalInputs,
      comparisonStatus: comparisonStatus,
      officialTornadoAlert: _hasOfficialTornadoAlert,
      samples: _tornadoSamples,
    );
    _updateMonitoringQuality();

    // Máquina de estados baseada em severidade e potencial de rotação.
    if (windSpeed > 75.0 ||
        rainRate > 50.0 ||
        severeStormRisk >= 75 ||
        _tornadoAssessment.state == 'AÇÃO IMEDIATA') {
      alertLevel = 3; // Evacuar
    } else if (windSpeed > 45.0 ||
        rainRate > 20.0 ||
        pressure < 990.0 ||
        severeStormRisk >= 50 ||
        rotationPotential >= 50) {
      alertLevel = 2; // Crítico
    } else if (windSpeed > 30.0 ||
        humidity > 85.0 ||
        severeStormRisk >= 25 ||
        rotationPotential >= 25) {
      alertLevel = 1; // Alerta
    } else {
      alertLevel = 0; // Normal
    }
    _windHistory.add(windSpeed);
    _rainHistory.add(rainRate);
    _temperatureHistory.add(temperature);
    _pressureHistory.add(pressure);
    if (_windHistory.length > _maxHistory) _windHistory.removeAt(0);
    if (_rainHistory.length > _maxHistory) _rainHistory.removeAt(0);
    if (_temperatureHistory.length > _maxHistory) {
      _temperatureHistory.removeAt(0);
    }
    if (_pressureHistory.length > _maxHistory) {
      _pressureHistory.removeAt(0);
    }
    _recalculateLocalIntelligence();
    if (useRealApi && hasLiveWeatherData) {
      unawaited(
        NotificationService.notifyRisk(
          alertLevel: alertLevel,
          severeStormRisk: severeStormRisk,
          rotationPotential: rotationPotential,
          location: locationName.isNotEmpty ? locationName : city,
          source: weatherDataSource,
          dataTimestamp: lastWeatherUpdate,
        ),
      );
      unawaited(
        NotificationService.notifyAtmosphericAnomaly(
          anomalyScore: atmosphericAnomaly,
          summary: anomalySummary,
          location: locationName.isNotEmpty ? locationName : city,
          source: weatherDataSource,
          dataTimestamp: lastWeatherUpdate,
        ),
      );
      unawaited(
        NotificationService.notifyTornadoAssessment(
          assessment: _tornadoAssessment,
          location: locationName.isNotEmpty ? locationName : city,
          source: weatherDataSource,
          dataTimestamp: lastWeatherUpdate,
        ),
      );
    }
  }

  void _recalculateLocalIntelligence() {
    final samples = _localWeatherProfile;
    if (samples.length < 3) {
      atmosphericAnomaly = 0;
      localProfileDeviation = 0;
      anomalySummary = 'Construindo histórico local';
    } else {
      final averageTemperature = _average(
        samples.map((entry) => entry.temperature),
      );
      final averagePressure = _average(samples.map((entry) => entry.pressure));
      final averageWind = _average(samples.map((entry) => entry.windSpeed));
      final temperatureDelta = (temperature - averageTemperature).abs();
      final pressureDelta = (pressure - averagePressure).abs();
      final windDelta = (windSpeed - averageWind).abs();
      atmosphericAnomaly = [
        (temperatureDelta / 8) * 35,
        (pressureDelta / 12) * 35,
        (windDelta / 25) * 30,
      ].reduce((left, right) => left + right).clamp(0, 100);
      localProfileDeviation = atmosphericAnomaly;
      anomalySummary = atmosphericAnomaly >= 70
          ? 'Mudança atmosférica fora do padrão local'
          : atmosphericAnomaly >= 40
          ? 'Mudança atmosférica acima do padrão'
          : 'Condições próximas do padrão local';
    }
    safetyAction = _getSafetyAction();
  }

  String _getSafetyAction() {
    if (hardwareTelemetry?.alert == 'EMERGENCIA') {
      return 'E-STOP ativo: sistema parado até reinicialização';
    }
    return alertLevel >= 3
        ? 'Procure abrigo e consulte a Defesa Civil'
        : alertLevel >= 2
        ? 'Mantenha-se em local protegido e acompanhe o radar'
        : alertLevel >= 1
        ? 'Acompanhe a evolução nos próximos minutos'
        : 'Monitoramento normal';
  }

  double _average(Iterable<double> values) {
    final list = values.toList(growable: false);
    if (list.isEmpty) return 0;
    return list.reduce((left, right) => left + right) / list.length;
  }

  void _updatePhysics() {
    final random = Random();
    if (!mounted || useRealApi) return;
    setState(() {
      if (isStormActive) {
        temperature = 19.5 + random.nextDouble();
        humidity = 92.0 + random.nextDouble() * 2;
        // Queda de pressão progressiva no cenário simulado.
        pressure = max(pressure - 0.15, 975.0) + (random.nextDouble() - 0.5);
        windSpeed = 82.5 + random.nextDouble() * 5;
        gustSpeed = windSpeed * (1.6 + random.nextDouble() * 0.4);
        rainRate = 55.0 + random.nextDouble() * 3;
      } else {
        temperature = 24.5 + (random.nextDouble() - 0.5);
        humidity = 65.0 + (random.nextDouble() - 0.5) * 2;
        // Recuperação gradual da pressão
        pressure = min(pressure + 0.1, 1013.2) + (random.nextDouble() - 0.5);
        windSpeed = 12.0 + (random.nextDouble() - 0.5) * 3;
        gustSpeed = windSpeed * (1.1 + random.nextDouble() * 0.15);
        rainRate = 0.0;
      }
      cape = isStormActive ? 2200 : 450;
      upperWindSpeed = isStormActive ? windSpeed * 1.8 : windSpeed * 1.1;
      windDirection = isStormActive ? 220 : 90;
      upperWindDirection = isStormActive ? 280 : 100;
      verticalShear = _calculateVerticalShear(
        windSpeed,
        windDirection,
        upperWindSpeed,
        upperWindDirection,
      );
      hasPhysicalInputs = true;
      dewPoint = _calcDewPoint(temperature, humidity);
      _afterDataUpdate();
    });
  }

  double _directionDifference(double first, double second) {
    final difference = (first - second).abs() % 360;
    return difference > 180 ? 360 - difference : difference;
  }

  Color _getAlertColor() {
    switch (alertLevel) {
      case 3:
        return Colors.red;
      case 2:
        return Colors.orange;
      case 1:
        return Colors.amber;
      default:
        return Colors.green;
    }
  }

  String _getAlertText() {
    if (hardwareTelemetry?.alert == 'EMERGENCIA') {
      return 'E-STOP ATIVO: SISTEMA PARADO ATÉ REINICIALIZAÇÃO';
    }
    if (alertLevel == 0 && useRealApi && (!hasLiveWeatherData || lastWeatherUpdate == null ||
        DateTime.now().difference(lastWeatherUpdate!) > _maxWeatherDataAge)) {
      return 'SEM LEITURA ATUAL CONFIRMADA • CONSULTE ALERTAS OFICIAIS';
    }
    switch (alertLevel) {
      case 3:
        if (rotationPotential >= 75) {
          return "ALERTA MÁXIMO: POTENCIAL MUITO ELEVADO • CONSULTE ALERTAS OFICIAIS";
        }
        if (severeStormRisk >= 75) {
          return "ALERTA MÁXIMO: AMBIENTE MUITO INSTÁVEL • CONSULTE ALERTAS OFICIAIS";
        }
        return "ALERTA MÁXIMO: CONDIÇÕES SEVERAS";
      case 2:
        return "ATENÇÃO: AMBIENTE FAVORÁVEL A TEMPESTADE SEVERA";
      case 1:
        return "ATENÇÃO: INSTABILIDADE ATMOSFÉRICA";
      default:
        return "SISTEMA OPERANDO EM NORMALIDADE";
    }
  }

  void _setMode(bool real) {
    if (useRealApi == real) {
      if (real) _fetchRealWeather();
      return;
    }
    setState(() {
      useRealApi = real;
      ++_weatherRequestId;
      ++_officialAlertRequestId;
      officialAlerts = [];
      officialAlertsLoading = false;
      officialAlertsUnavailable = true;
      apiStatus = real ? "CONECTANDO..." : "SIMULAÇÃO • CENÁRIO CALMO";
      apiLoading = false;
      lastWeatherUpdate = null;
      hasLiveWeatherData = false;
      weatherDataSource = real
          ? "Nenhuma fonte confirmada"
          : "Cenário de simulação";
      pressureReference = real ? "superfície" : "simulação";
      comparisonSource = "";
      comparisonStatus = "SEM COMPARAÇÃO";
      regionScope = real ? "LOCALIZAÇÃO PENDENTE" : "SIMULAÇÃO REGIONAL";
      isStormActive = false;
      _pressureSamples.clear();
      pressureTrend3h = 0;
      hasPressureTrend = false;
      _windHistory.clear();
      _rainHistory.clear();
      severeStormRisk = 0;
      rotationPotential = 0;
      gustRange = "—";
      alertLevel = 0;
      cape = 0;
      upperWindSpeed = 0;
      windDirection = 0;
      upperWindDirection = 0;
      verticalShear = 0;
      hasPhysicalInputs = false;
      if (!real) {
        temperature = 24.5;
        humidity = 65;
        pressure = 1013.2;
        windSpeed = 12;
        gustSpeed = 14;
        rainRate = 0;
        dewPoint = _calcDewPoint(temperature, humidity);
      }
    });
    if (real) {
      ++_weatherRequestId;
      if (latitude == null) {
        _getLocation();
      } else {
        _fetchRealWeather();
      }
      // Volta o circuito aos potenciômetros ao sair da simulação.
      if (_circuitSimulatorActive) _setCircuitSimulator(false);
    } else {
      _updatePhysics();
      // Na simulação, o cenário do app passa a comandar o Proteus.
      _setCircuitSimulator(true, quiet: true);
    }
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await FirebaseAuth.instance.signOut();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível sair da conta: ${error.message ?? error.code}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível sair da conta: $error')),
      );
    }
  }

  void _showSettingsDialog() {
    final cityCtrl = TextEditingController(text: city);
    final ecowittHostCtrl = TextEditingController(text: ecowittGatewayHost);
    final syncEndpointCtrl = TextEditingController(
      text: _reportSyncSettings.endpoint,
    );
    final syncTokenCtrl = TextEditingController(
      text: _reportSyncSettings.token,
    );
    var notificationPreferences = _notificationPreferences;
    var citySuggestions = <_LocationSuggestion>[];
    var citySearchLoading = false;
    Timer? citySearchTimer;
    var citySearchRequestId = 0;
    var savingLocation = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, dialogSetState) {
          Future<void> searchCities(String value) async {
            citySearchTimer?.cancel();
            final requestId = ++citySearchRequestId;
            final query = value.trim();
            if (query.length < 2) {
              dialogSetState(() {
                citySuggestions = [];
                citySearchLoading = false;
              });
              return;
            }
            citySearchTimer = Timer(
              const Duration(milliseconds: 350),
              () async {
                if (!ctx.mounted) return;
                dialogSetState(() => citySearchLoading = true);
                try {
                  final suggestions = await _searchCitySuggestions(query);
                  if (!ctx.mounted || requestId != citySearchRequestId) return;
                  dialogSetState(() {
                    citySuggestions = suggestions;
                    citySearchLoading = false;
                  });
                } catch (_) {
                  if (ctx.mounted && requestId == citySearchRequestId) {
                    dialogSetState(() {
                      citySuggestions = [];
                      citySearchLoading = false;
                    });
                  }
                }
              },
            );
          }

          return AlertDialog(
            backgroundColor: const Color(0xFF141B33),
            title: const Text(
              "Local de monitoramento",
              style: TextStyle(fontSize: 16),
            ),
            content: SizedBox(
              width: 520,
              height: MediaQuery.sizeOf(ctx).height * 0.68,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_firebaseReady) ...[
                      Card(
                        margin: EdgeInsets.zero,
                        color: const Color(0xFF202A4A),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: const Text(
                            'Conta conectada',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            FirebaseAuth.instance.currentUser?.email ??
                                'Usuário autenticado',
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isSigningOut
                              ? null
                              : () async {
                                  final shouldSignOut = await showDialog<bool>(
                                    context: ctx,
                                    builder: (confirmContext) => AlertDialog(
                                      title: const Text('Sair da conta?'),
                                      content: const Text(
                                        'Você precisará fazer login novamente para '
                                        'acessar o VortexGuard.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(
                                            confirmContext,
                                            false,
                                          ),
                                          child: const Text('CANCELAR'),
                                        ),
                                        FilledButton(
                                          onPressed: () => Navigator.pop(
                                            confirmContext,
                                            true,
                                          ),
                                          child: const Text('SAIR'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (shouldSignOut != true || !ctx.mounted) {
                                    return;
                                  }
                                  await _signOut();
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                          icon: const Icon(
                            Icons.logout,
                            color: Colors.redAccent,
                          ),
                          label: Text(
                            _isSigningOut ? 'SAINDO...' : 'SAIR DA CONTA',
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      ),
                      const Divider(height: 24),
                    ],
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'NOTIFICAÇÕES',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Alertas oficiais'),
                      subtitle: const Text('Avisos recebidos do INMET.'),
                      value: notificationPreferences.officialAlerts,
                      onChanged: (value) {
                        notificationPreferences = notificationPreferences
                            .copyWith(officialAlerts: value);
                        dialogSetState(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Risco severo'),
                      subtitle: const Text(
                        'Vento, chuva e risco meteorológico local.',
                      ),
                      value: notificationPreferences.severeRisk,
                      onChanged: (value) {
                        notificationPreferences = notificationPreferences
                            .copyWith(severeRisk: value);
                        dialogSetState(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Sentinela de tornado'),
                      subtitle: const Text(
                        'Potencial ambiental e estado de ação imediata.',
                      ),
                      value: notificationPreferences.tornadoAssessments,
                      onChanged: (value) {
                        notificationPreferences = notificationPreferences
                            .copyWith(tornadoAssessments: value);
                        dialogSetState(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Mudanças atmosféricas incomuns'),
                      subtitle: const Text('Desvios do histórico local.'),
                      value: notificationPreferences.atmosphericAnomalies,
                      onChanged: (value) {
                        notificationPreferences = notificationPreferences
                            .copyWith(atmosphericAnomalies: value);
                        dialogSetState(() {});
                      },
                    ),
                    DropdownButtonFormField<int>(
                      initialValue: notificationPreferences.minimumAlertLevel,
                      decoration: const InputDecoration(
                        labelText: 'Nível mínimo para alerta severo',
                        prefixIcon: Icon(Icons.warning_amber),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 1,
                          child: Text('Nível 1 — atenção'),
                        ),
                        DropdownMenuItem(
                          value: 2,
                          child: Text('Nível 2 — crítico'),
                        ),
                        DropdownMenuItem(
                          value: 3,
                          child: Text('Nível 3 — máximo'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        notificationPreferences = notificationPreferences
                            .copyWith(minimumAlertLevel: value);
                        dialogSetState(() {});
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue:
                                notificationPreferences.quietStartHour,
                            decoration: const InputDecoration(
                              labelText: 'Silêncio inicia',
                            ),
                            items: List.generate(
                              24,
                              (hour) => DropdownMenuItem(
                                value: hour,
                                child: Text(
                                  '${hour.toString().padLeft(2, '0')}:00',
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              if (value == null) return;
                              notificationPreferences = notificationPreferences
                                  .copyWith(quietStartHour: value);
                              dialogSetState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: notificationPreferences.quietEndHour,
                            decoration: const InputDecoration(
                              labelText: 'Silêncio termina',
                            ),
                            items: List.generate(
                              24,
                              (hour) => DropdownMenuItem(
                                value: hour,
                                child: Text(
                                  '${hour.toString().padLeft(2, '0')}:00',
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              if (value == null) return;
                              notificationPreferences = notificationPreferences
                                  .copyWith(quietEndHour: value);
                              dialogSetState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        notificationPreferences.quietHoursEnabled
                            ? 'Alertas rotineiros serão silenciados nesse intervalo; alertas oficiais e ações imediatas continuam.'
                            : 'Horário silencioso desativado.',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: () async {
                            await NotificationService.muteFor(
                              const Duration(hours: 1),
                            );
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Notificações silenciadas por 1 hora.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.notifications_off, size: 16),
                          label: const Text('Silenciar 1h'),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await NotificationService.unmute();
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Notificações reativadas.'),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.notifications_active,
                            size: 16,
                          ),
                          label: const Text('Reativar'),
                        ),
                      ],
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Usar estação local quando disponível'),
                      subtitle: const Text(
                        'Quando integrada, tenta a Ecowitt e mantém as APIs como fallback.',
                      ),
                      value: useLocalStationWhenAvailable,
                      onChanged: (value) {
                        dialogSetState(() {
                          useLocalStationWhenAvailable = value;
                        });
                        setState(() {
                          useLocalStationWhenAvailable = value;
                        });
                        _persistWeatherState();
                      },
                    ),
                    const Divider(),
                    TextField(
                      controller: cityCtrl,
                      onChanged: searchCities,
                      decoration: const InputDecoration(
                        labelText: "Cidade ou localidade no mundo",
                        hintText: "Ex.: Porto Alegre, Oklahoma City ou Londres",
                        prefixIcon: Icon(Icons.location_city),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          await _useDeviceLocationAsMonitor();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        icon: const Icon(Icons.my_location, size: 16),
                        label: const Text('Monitorar onde estou agora'),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Todos os municípios de MG, PR, SC e RS'),
                      onPressed: () async {
                        final selected = await showDialog<String>(
                          context: ctx,
                          builder: (_) => const RegionalMunicipalityDialog(),
                        );
                        if (selected == null || !ctx.mounted) return;
                        citySearchTimer?.cancel();
                        ++citySearchRequestId;
                        cityCtrl.text = selected;
                        dialogSetState(() {
                          citySuggestions = [];
                          citySearchLoading = false;
                        });
                      },
                    ),
                    const WeatherSourceCredits(),
                    if (citySearchLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                    if (citySuggestions.isNotEmpty)
                      Card(
                        margin: const EdgeInsets.only(top: 8),
                        color: const Color(0xFF1C2746),
                        child: Column(
                          children: citySuggestions
                              .map(
                                (suggestion) => ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.place_outlined),
                                  title: Text(suggestion.name),
                                  subtitle: Text(suggestion.subtitle),
                                  onTap: () {
                                    citySearchTimer?.cancel();
                                    ++citySearchRequestId;
                                    cityCtrl.text = suggestion.query;
                                    cityCtrl.selection =
                                        TextSelection.collapsed(
                                          offset: cityCtrl.text.length,
                                        );
                                    dialogSetState(() {
                                      citySuggestions = [];
                                      citySearchLoading = false;
                                    });
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: ecowittHostCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: "Gateway Ecowitt WS90/GW2000 (opcional)",
                        hintText: "Ex.: 192.168.1.50",
                        prefixIcon: Icon(Icons.sensors),
                      ),
                      onChanged: (_) => dialogSetState(() {}),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        ecowittHostCtrl.text.trim().isEmpty
                            ? "Estação local: não configurada. Nenhuma leitura será inventada."
                            : "Endereço salvo para integração local após a estação estar conectada.",
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const Divider(),
                    TextField(
                      controller: syncEndpointCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Servidor de relatos (opcional)',
                        hintText: 'https://seu-servidor/vortexguard',
                        prefixIcon: Icon(Icons.cloud_sync),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: syncTokenCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Token de sincronização',
                        hintText: 'Token Bearer fornecido pelo servidor',
                        prefixIcon: Icon(Icons.key),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'O servidor recebe relatos com coordenadas aproximadas e '
                        'deve usar HTTPS. Sem endpoint, os relatos permanecem locais.',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "A cidade será localizada por geocodificação real. "
                      "O app não considera uma cidade como área de tornado sem dados e alertas oficiais.",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("CANCELAR"),
              ),
              FilledButton(
                onPressed: savingLocation ? null : () async {
                  final selected = cityCtrl.text.trim();
                  if (selected.isEmpty) return;
                  dialogSetState(() => savingLocation = true);
                  (double, double, String)? resolvedLocation;
                  if (useRealApi) {
                    try {
                      resolvedLocation = await _geocodeCity(selected);
                    } catch (error) {
                      if (!mounted || !ctx.mounted) return;
                      dialogSetState(() => savingLocation = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Localidade inválida: $error')),
                      );
                      return;
                    }
                  }
                  if (!mounted || !ctx.mounted) return;
                  if (cityCtrl.text.trim() != selected) {
                    dialogSetState(() => savingLocation = false);
                    return;
                  }
                  Navigator.pop(ctx);
                  setState(() {
                    if (city != selected || latitude != resolvedLocation?.$1 ||
                        longitude != resolvedLocation?.$2) {
                      _pressureSamples.clear();
                      _tornadoSamples.clear();
                      _climateSamples24h.clear();
                      _windHistory.clear();
                      _rainHistory.clear();
                      _temperatureHistory.clear();
                      _pressureHistory.clear();
                      officialAlerts = [];
                      officialAlertsLoading = false;
                      officialAlertsUnavailable = true;
                      weatherDataSource = 'Nenhuma fonte confirmada';
                      comparisonStatus = 'SEM COMPARAÇÃO';
                      comparisonSource = '';
                      isFallbackWeatherSource = false;
                      regionScope = 'LOCALIZAÇÃO PENDENTE';
                      hasPhysicalInputs = false;
                      hasLiveWeatherData = false;
                      lastWeatherUpdate = null;
                      hasPressureTrend = false;
                      pressureTrend3h = 0;
                      severeStormRisk = 0;
                      rotationPotential = 0;
                      alertLevel = 0;
                      apiStatus = 'AGUARDANDO DADOS DO NOVO LOCAL';
                      _tornadoAssessment = TornadoIntelligence.assess(
                        environmentalPotential: 0,
                        severeStormRisk: 0,
                        gustSpeed: 0,
                        hasPhysicalInputs: false,
                        comparisonStatus: 'SEM COMPARAÇÃO',
                        officialTornadoAlert: false,
                        samples: [],
                      );
                      _tornadoEvidence = const TornadoEvidenceAssessment(
                        score: 0,
                        level: 'SEM CONFIRMAÇÃO',
                        summary: 'Aguardando dados do novo município.',
                      );
                      _updateMonitoringQuality();
                    }
                    city = selected;
                    ecowittGatewayHost = ecowittHostCtrl.text.trim();
                    latitude = resolvedLocation?.$1;
                    longitude = resolvedLocation?.$2;
                    locationName = resolvedLocation?.$3 ?? '';
                    ++_locationRequestId;
                    ++_weatherRequestId;
                    ++_officialAlertRequestId;
                    _notificationPreferences = notificationPreferences;
                  });
                  unawaited(
                    NotificationService.savePreferences(
                      notificationPreferences,
                    ),
                  );
                  unawaited(
                    _reportSyncService.saveSettings(
                      endpoint: syncEndpointCtrl.text,
                      token: syncTokenCtrl.text,
                    ),
                  );
                  _reportSyncSettings = ReportSyncSettings(
                    endpoint: syncEndpointCtrl.text.trim(),
                    token: syncTokenCtrl.text.trim(),
                  );
                  reportSyncStatus = _reportSyncSettings.isConfigured
                      ? 'Servidor configurado; sincronização pendente'
                      : 'Sincronização online não configurada';
                  if (useRealApi) {
                    _fetchRealWeather();
                    _fetchOfficialAlerts();
                  }
                  if (_reportSyncSettings.isConfigured) {
                    unawaited(_syncReports());
                  }
                },
                child: const Text("SALVAR"),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() => citySearchTimer?.cancel());
  }

  Future<List<_LocationSuggestion>> _searchCitySuggestions(String query) async {
    final uri = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeComponent(query)}&count=50&language=pt',
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw StateError('Serviço de localização indisponível');
    }
    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic> || payload['results'] is! List) {
      return const [];
    }
    return (payload['results'] as List)
        .whereType<Map<String, dynamic>>()
        .map(_LocationSuggestion.fromJson)
        .whereType<_LocationSuggestion>()
        .toList(growable: false);
  }

  Future<void> _syncReports() async {
    if (!_reportSyncSettings.isConfigured) {
      if (mounted) {
        setState(
          () => reportSyncStatus = 'Sincronização online não configurada',
        );
      }
      return;
    }
    if (mounted) setState(() => reportSyncStatus = 'Sincronizando relatos...');
    try {
      final result = await _reportSyncService.sync(_weatherReports);
      if (result.reports.isNotEmpty) {
        await _weatherPersistence.mergeReports(result.reports);
      }
      final merged =
          {
              for (final report in [..._weatherReports, ...result.reports])
                report.id: report,
            }.values.toList()
            ..sort((left, right) => right.timestamp.compareTo(left.timestamp));
      if (!mounted) return;
      setState(() {
        _weatherReports = merged.take(20).toList(growable: false);
        reportSyncStatus =
            '${result.serverMessage} • ${result.downloaded} próximo(s)';
      });
    } catch (error) {
      debugPrint('Falha ao sincronizar relatos: $error');
      if (mounted) {
        setState(() => reportSyncStatus = 'Falha na sincronização: $error');
      }
    }
  }

  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  /// Animação de entrada escalonada (fade + slide) para os cards.
  Widget _stagger(int index, Widget child) {
    final start = (index * 0.07).clamp(0.0, 0.55);
    final anim = CurvedAnimation(
      parent: _entryController,
      curve: Interval(start, start + 0.45, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alertColor = _getAlertColor();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D1430), Color(0xFF0B1020), Color(0xFF070B16)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _spinController,
                  builder: (_, __) => CustomPaint(
                    painter: _VortexWallpaperPainter(_spinController.value),
                  ),
                ),
              ),
            ),
            // Brilhos decorativos de fundo
            Positioned(
              top: -120,
              right: -80,
              child: _glow(const Color(0xFF4F8CFF), 320, 0.14),
            ),
            Positioned(
              bottom: -100,
              left: -90,
              child: _glow(const Color(0xFF22D3EE), 280, 0.10),
            ),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  if (useRealApi) {
                    await _fetchRealWeather();
                  }
                },
                color: const Color(0xFF22D3EE),
                backgroundColor: const Color(0xFF141B33),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(alertColor),
                      const SizedBox(height: 20),
                      _stagger(0, _buildAlertBanner(alertColor)),
                      const SizedBox(height: 16),
                      _stagger(1, _buildOfficialAlertsCard()),
                      const SizedBox(height: 16),
                      _stagger(2, _buildOperationalReadinessCard()),
                      const SizedBox(height: 16),
                      _stagger(2, _build24HourMonitorCard()),
                      const SizedBox(height: 16),
                      _stagger(3, _buildAdaptiveShieldCard()),
                      const SizedBox(height: 16),
                      _stagger(3, _buildCircuitSimulatorCard()),
                      const SizedBox(height: 16),
                      _stagger(4, _buildSafetyCapsule()),
                      const SizedBox(height: 16),
                      _stagger(5, _buildAtmosphericAnomalyCard()),
                      const SizedBox(height: 16),
                      _stagger(6, _buildCollaborativeReportsCard()),
                      const SizedBox(height: 16),
                      _stagger(7, _buildModeSelector()),
                      const SizedBox(height: 16),
                      _stagger(8, _buildRotationCard()),
                      const SizedBox(height: 16),
                      _stagger(9, _buildSevereStormCard()),
                      const SizedBox(height: 20),
                      _stagger(8, _buildLcdPanel()),
                      const SizedBox(height: 20),
                      _stagger(9, _buildEvidenceCard()),
                      const SizedBox(height: 20),
                      _stagger(10, _buildConvergenceCard()),
                      const SizedBox(height: 20),
                      _buildSectionTitle("SINAIS PARA DETECÇÃO DE TORNADOS"),
                      const SizedBox(height: 12),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1.25,
                        children: [
                          _buildSensorCard(
                            "Vento",
                            windSpeed,
                            "km/h",
                            Icons.air,
                            const Color(0xFF22D3EE),
                            _windHistory,
                            100,
                          ),
                          _buildSensorCard(
                            "Precipitação",
                            rainRate,
                            "mm",
                            Icons.water_drop,
                            const Color(0xFF4F8CFF),
                            _rainHistory,
                            60,
                          ),
                          _buildSensorCard(
                            "Temperatura",
                            temperature,
                            "°C",
                            Icons.thermostat,
                            const Color(0xFFFFA94D),
                            null,
                            0,
                          ),
                          _buildSensorCard(
                            "Pressão",
                            pressure,
                            "hPa",
                            Icons.speed,
                            const Color(0xFFB197FC),
                            null,
                            0,
                          ),
                          _buildSensorCard(
                            "Rajada",
                            gustSpeed,
                            "km/h",
                            Icons.storm,
                            const Color(0xFFFF6B6B),
                            null,
                            0,
                          ),
                          _buildSensorCard(
                            "Ponto Orvalho",
                            dewPoint,
                            "°C",
                            Icons.dew_point,
                            const Color(0xFF63E6BE),
                            null,
                            0,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (!useRealApi) _buildStormButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow(Color color, double size, double opacity) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color alertColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4F8CFF), Color(0xFF22D3EE)],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F8CFF).withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) => Transform.rotate(
              angle: (_pulseController.value - 0.5) * 0.16,
              child: Transform.scale(
                scale: 0.94 + (_pulseController.value * 0.12),
                child: child,
              ),
            ),
            child: const Icon(Icons.tornado, color: Colors.white, size: 26),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "VORTEXGUARD",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "$apiStatus • ${_twoDigits(_now.hour)}:${_twoDigits(_now.minute)}:${_twoDigits(_now.second)}",
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                deviceLocationName.isEmpty
                    ? 'Localização do dispositivo: não disponível'
                    : 'Você está em: $deviceLocationName',
                style: TextStyle(
                  color: deviceLocationName.isEmpty
                      ? Colors.grey.shade600
                      : const Color(0xFF63E6BE),
                  fontSize: 10,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: gpsLoading ? null : _getLocation,
          icon: gpsLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  deviceLatitude != null
                      ? Icons.gps_fixed
                      : Icons.gps_not_fixed,
                  color: deviceLatitude != null
                      ? const Color(0xFF22D3EE)
                      : Colors.grey.shade400,
                  size: 20,
                ),
        ),
        IconButton(
          tooltip: "Abrir radar meteorológico",
          onPressed: _openRadarScreen,
          icon: Icon(Icons.radar, color: Colors.grey.shade400, size: 20),
        ),
        IconButton(
          tooltip: "Abrir histórico meteorológico",
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WeatherHistoryScreen()),
            );
          },
          icon: Icon(Icons.history, color: Colors.grey.shade400, size: 20),
        ),
        IconButton(
          onPressed: _showSettingsDialog,
          icon: Icon(Icons.settings, color: Colors.grey.shade400, size: 20),
        ),
        if (_firebaseReady)
          IconButton(
            tooltip: 'Sair da conta',
            onPressed: _isSigningOut ? null : _signOut,
            icon: Icon(Icons.logout, color: Colors.grey.shade400, size: 20),
          ),
        FadeTransition(
          opacity: Tween(begin: 0.35, end: 1.0).animate(_pulseController),
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: alertColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: alertColor.withValues(alpha: 0.7),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertBanner(Color alertColor) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            alertColor.withValues(alpha: 0.25),
            alertColor.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: alertColor.withValues(alpha: 0.8),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(color: alertColor.withValues(alpha: 0.25), blurRadius: 20),
        ],
      ),
      child: Row(
        children: [
          alertLevel >= 2
              ? FadeTransition(
                  opacity: Tween(
                    begin: 0.4,
                    end: 1.0,
                  ).animate(_pulseController),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: alertColor,
                    size: 30,
                  ),
                )
              : Icon(
                  alertLevel == 1
                      ? Icons.error_outline
                      : Icons.check_circle_outline,
                  color: alertColor,
                  size: 30,
                ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "NÍVEL $alertLevel",
                  style: TextStyle(
                    color: alertColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _getAlertText(),
                  style: TextStyle(
                    color: alertColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficialAlertsCard() {
    if (!useRealApi) return const SizedBox.shrink();
    final borderColor = officialAlerts.isNotEmpty
        ? Colors.orange
        : const Color(0xFF22D3EE);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified, color: borderColor, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "ALERTAS OFICIAIS • INMET",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (officialAlertsLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                IconButton(
                  tooltip: "Atualizar alertas oficiais",
                  onPressed: _fetchOfficialAlerts,
                  icon: const Icon(Icons.refresh, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          if (officialAlertsUnavailable)
            Text(
              "Avisos oficiais não verificados integralmente. Consulte o INMET.",
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
            ),
          if (officialAlerts.isEmpty && !officialAlertsLoading &&
              !officialAlertsUnavailable)
            Text(
              "Nenhum aviso localizado nesta consulta; isso não significa ausência de risco.",
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
            ),
          ...officialAlerts.take(3).map(_buildOfficialAlertRow),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                officialAlertsUnavailable
                    ? Icons.help_outline
                    : _hasOfficialTornadoAlert
                    ? Icons.warning_rounded
                    : Icons.check_circle_outline,
                color: officialAlertsUnavailable
                    ? Colors.grey.shade500
                    : _hasOfficialTornadoAlert
                    ? Colors.redAccent
                    : Colors.greenAccent,
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _hasOfficialTornadoAlert
                      ? "Tornado mencionado em alerta oficial"
                      : officialAlertsUnavailable
                      ? "Confirmação oficial indisponível"
                      : "Nenhum tornado confirmado por fonte oficial",
                  style: TextStyle(
                    color: officialAlertsUnavailable
                        ? Colors.grey.shade500
                        : _hasOfficialTornadoAlert
                        ? Colors.redAccent
                        : Colors.greenAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "Alertas emitidos por órgão oficial. A lista pode incluir áreas fora da cidade monitorada.",
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildOperationalReadinessCard() {
    final qualityColor = switch (monitoringQuality.level) {
      MonitoringQualityLevel.good => Colors.greenAccent,
      MonitoringQualityLevel.caution => Colors.orangeAccent,
      MonitoringQualityLevel.unavailable => Colors.redAccent,
    };
    final radarStatus = _loadedRadarStatus();
    final tornadoEvidence = _tornadoAssessment.hasDopplerEvidence
        ? 'EVIDÊNCIA DOPPLER'
        : 'SEM CONFIRMAÇÃO DOPPLER';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: qualityColor.withValues(alpha: 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.dashboard_customize, color: qualityColor),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'CENTRO DE CONFIABILIDADE',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Text(
                '${monitoringQuality.score}%',
                style: TextStyle(
                  color: qualityColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Estado geral: ${monitoringQuality.label} • ${monitoringQuality.detail}',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 12),
          _readinessRow(
            icon: Icons.cloud_queue,
            title: 'Fonte meteorológica',
            value: weatherDataSource,
            color: qualityColor,
          ),
          if (useRealApi) const WeatherSourceCredits(),
          _readinessRow(
            icon: Icons.radar,
            title: 'Radar e rastreamento',
            value: radarStatus,
            color: Colors.cyanAccent,
          ),
          _readinessRow(
            icon: Icons.cyclone,
            title: 'Evidência tornádica',
            value: '$tornadoEvidence • ${_tornadoAssessment.state}',
            color: _getAlertColor(),
          ),
          _readinessRow(
            icon: Icons.campaign,
            title: 'Alertas oficiais',
            value: officialAlertsUnavailable
                ? 'INMET indisponível nesta atualização'
                : officialAlerts.isEmpty
                ? 'Nenhum alerta localizado'
                : '${officialAlerts.length} alerta(s) localizado(s)',
            color: officialAlertsUnavailable
                ? Colors.orangeAccent
                : Colors.greenAccent,
          ),
          _readinessRow(
            icon: Icons.wifi_off,
            title: 'Modo offline',
            value: isFallbackWeatherSource || !hasLiveWeatherData
                ? 'Última leitura preservada; atualização pendente'
                : 'Fontes online disponíveis',
            color: isFallbackWeatherSource || !hasLiveWeatherData
                ? Colors.orangeAccent
                : Colors.greenAccent,
          ),
          _readinessRow(
            icon: Icons.lock_outline,
            title: 'Privacidade',
            value: 'Histórico local; relatos sincronizados somente com servidor configurado',
            color: Colors.lightBlueAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildAdaptiveShieldCard() {
    final telemetry = hardwareTelemetry;
    final window = telemetry?.reactionWindowSeconds;
    final shield = telemetry?.shield ?? 'AGUARDANDO';
    final cardColor = telemetry == null
        ? Colors.blueGrey
        : telemetry.alert == 'TORNADO' || telemetry.alert == 'EMERGENCIA'
        ? Colors.redAccent
        : Colors.cyanAccent;
    final windowLabel = window == null
        ? 'sem telemetria'
        : window == 0
        ? 'agora'
        : '${window}s';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_moon, color: cardColor),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'ESCUDO ADAPTATIVO',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Text(
                shield,
                style: TextStyle(color: cardColor, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Conceito experimental: o circuito estima uma janela de reação e '
            'sincroniza o estado com o VortexGuard.',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 10),
          _readinessRow(
            icon: Icons.timer_outlined,
            title: 'Janela experimental',
            value: windowLabel,
            color: cardColor,
          ),
          _readinessRow(
            icon: Icons.sensors,
            title: 'Dispositivo',
            value: hardwareConnectionStatus,
            color: cardColor,
          ),
          _readinessRow(
            icon: Icons.route,
            title: 'Orientação',
            value: telemetry?.route ?? 'aguardando leitura',
            color: Colors.lightBlueAccent,
          ),
          const SizedBox(height: 4),
          Text(
            'Comandos remotos (MQTT ${_hardwareTelemetryService.host})',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _remoteCommandButton(
                Icons.volume_off,
                'Buzzer OFF',
                'buzzer',
                'OFF',
              ),
              _remoteCommandButton(
                Icons.volume_up,
                'Buzzer ON',
                'buzzer',
                'ON',
              ),
              _remoteCommandButton(Icons.play_circle, 'Demo ON', 'demo', 'ON'),
              _remoteCommandButton(
                Icons.stop_circle,
                'Demo OFF',
                'demo',
                'OFF',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Simulador do app ligado ao circuito Proteus: envia vento e pressão ao
  /// ATmega a cada segundo (vortexguard/command/data → gateway → COMPIM).
  Widget _buildCircuitSimulatorCard() {
    const accent = Colors.orangeAccent;
    final telemetry = hardwareTelemetry;
    final circuitSource = telemetry == null
        ? 'sem telemetria do circuito'
        : '${telemetry.windKmh.round()} km/h • '
              '${telemetry.pressureHpa.round()} hPa • ${telemetry.alert} '
              '(fonte ${telemetry.source})';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune, color: accent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'SIMULADOR → PROTEUS',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Switch(
                value: _circuitSimulatorActive,
                activeThumbColor: accent,
                onChanged: _setCircuitSimulator,
              ),
            ],
          ),
          Text(
            useRealApi
                ? 'Modo API REAL: ligado, o app envia os valores abaixo ao '
                      'ATmega pela nuvem e pelo COMPIM; o LCD mostra "A" e os '
                      'LEDs seguem o nível calculado no circuito. Desligado, o '
                      'circuito volta aos potenciômetros.'
                : 'Modo SIMULAÇÃO: o cenário do app (calmo ou tempestade) é '
                      'enviado ao ATmega a cada segundo; o LCD do Proteus mostra '
                      '"A" e os LEDs seguem o nível calculado no circuito. Use o '
                      'botão de tempestade para mudar o cenário.',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 8),
          if (!useRealApi)
            _readinessRow(
              icon: Icons.send,
              title: 'Cenário enviado',
              value: _circuitSimulatorActive
                  ? '$_circuitWindToSend km/h • $_circuitPressureToSend hPa'
                  : 'envio desligado',
              color: accent,
            ),
          if (useRealApi) ...[
            Text(
              'Vento: $_simWindKmh km/h',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Slider(
              value: _simWindKmh.toDouble(),
              min: HardwareTelemetryService.minSimWindKmh.toDouble(),
              max: HardwareTelemetryService.maxSimWindKmh.toDouble(),
              divisions: 150,
              activeColor: accent,
              label: '$_simWindKmh km/h',
              onChanged: (value) => setState(() => _simWindKmh = value.round()),
            ),
            Text(
              'Pressão: $_simPressureHpa hPa',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Slider(
              value: _simPressureHpa.toDouble(),
              min: HardwareTelemetryService.minSimPressureHpa.toDouble(),
              max: HardwareTelemetryService.maxSimPressureHpa.toDouble(),
              divisions: 200,
              activeColor: accent,
              label: '$_simPressureHpa hPa',
              onChanged: (value) =>
                  setState(() => _simPressureHpa = value.round()),
            ),
          ],
          _readinessRow(
            icon: Icons.memory,
            title: 'Circuito',
            value: circuitSource,
            color: accent,
          ),
        ],
      ),
    );
  }

  /// Vento enviado ao Proteus: no modo SIMULAÇÃO vem do cenário do app; no
  /// modo API REAL vem dos controles deslizantes do cartão.
  int get _circuitWindToSend => useRealApi ? _simWindKmh : windSpeed.round();

  int get _circuitPressureToSend =>
      useRealApi ? _simPressureHpa : pressure.round();

  bool _sendCircuitReading() => _hardwareTelemetryService.sendSimulatedReading(
    _circuitWindToSend,
    _circuitPressureToSend,
  );

  void _setCircuitSimulator(bool active, {bool quiet = false}) {
    _circuitSimTimer?.cancel();
    _circuitSimTimer = null;
    if (active) {
      if (!_sendCircuitReading()) {
        if (!quiet && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sem conexão MQTT: simulador desligado'),
            ),
          );
        }
        if (mounted) setState(() => _circuitSimulatorActive = false);
        return;
      }
      _circuitSimTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        _sendCircuitReading();
      });
    } else {
      _hardwareTelemetryService.releaseToSensors();
    }
    if (mounted) setState(() => _circuitSimulatorActive = active);
  }

  Widget _remoteCommandButton(
    IconData icon,
    String label,
    String command,
    String value,
  ) {
    return OutlinedButton.icon(
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      onPressed: () {
        final sent = _hardwareTelemetryService.sendCommand(command, value);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              sent
                  ? 'Comando $label enviado ao VortexGuard'
                  : 'Sem conexão MQTT: comando não enviado',
            ),
          ),
        );
      },
    );
  }

  Widget _readinessRow({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(color: Colors.grey.shade300, fontSize: 11),
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _loadedRadarStatus() {
    return 'Refletividade RainViewer; vetor de célula não calculado';
  }

  Widget _buildSafetyCapsule() {
    final color = _getAlertColor();
    final hasLiveData = hasLiveWeatherData && !_isWeatherDataStale;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.18), const Color(0xFF141B33)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.health_and_safety, color: color, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'CÁPSULA DE SEGURANÇA',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    fontSize: 11,
                  ),
                ),
              ),
              _statusPill(
                hasLiveData ? 'DADOS AO VIVO' : 'DADOS LIMITADOS',
                hasLiveData ? Colors.greenAccent : Colors.orangeAccent,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            safetyAction,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Nível $alertLevel • risco severo ${severeStormRisk.toStringAsFixed(0)}% '
            '• potencial ambiental ${rotationPotential.toStringAsFixed(0)}%',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Próxima reavaliação automática em até 3 minutos. '
                  'Sem célula georreferenciada, não há ETA confiável de chegada.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
                ),
              ),
              IconButton(
                tooltip: 'Instruções de segurança',
                onPressed: _showSafetyInstructions,
                icon: Icon(Icons.menu_book, color: color),
              ),
              IconButton(
                tooltip: 'Abrir tela de emergência',
                onPressed: _openEmergencyScreen,
                icon: Icon(Icons.emergency, color: color),
              ),
              IconButton(
                tooltip: 'Abrir radar',
                onPressed: _openRadarScreen,
                icon: Icon(Icons.radar, color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAtmosphericAnomalyCard() {
    final color = atmosphericAnomaly >= 70
        ? Colors.redAccent
        : atmosphericAnomaly >= 40
        ? Colors.orangeAccent
        : Colors.greenAccent;
    final profileText = _localWeatherProfile.length < 3
        ? 'O perfil precisa de pelo menos 3 leituras locais.'
        : '${_localWeatherProfile.length} leituras comparadas nos últimos 7 dias.';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_graph, color: color, size: 21),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'GÊMEO METEOROLÓGICO LOCAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '${localProfileDeviation.toStringAsFixed(0)}%',
                style: TextStyle(color: color, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            anomalySummary,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'O app aprende o padrão da sua localização e procura desvios '
            'conjuntos de temperatura, pressão e vento.',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: atmosphericAnomaly / 100,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation(color),
          ),
          const SizedBox(height: 6),
          Text(
            profileText,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildCollaborativeReportsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF22D3EE).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups, color: Color(0xFF22D3EE), size: 21),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'REDE DE RELATOS LOCAIS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Registrar relato',
                onPressed: _showReportDialog,
                icon: const Icon(Icons.add_circle_outline),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                tooltip: 'Sincronizar relatos',
                onPressed: _reportSyncSettings.isConfigured
                    ? _syncReports
                    : _showSettingsDialog,
                icon: Icon(
                  _reportSyncSettings.isConfigured
                      ? Icons.sync
                      : Icons.cloud_off,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Text(
            _weatherReports.isEmpty
                ? 'Registre granizo, vento forte ou possível tornado. '
                      'O relato fica salvo neste dispositivo.'
                : '${_weatherReports.length} relato(s) neste dispositivo. '
                      'Sincronização online ainda não configurada.',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 5),
          Text(
            reportSyncStatus,
            style: TextStyle(
              color: _reportSyncSettings.isConfigured
                  ? Colors.cyanAccent
                  : Colors.grey.shade600,
              fontSize: 10,
            ),
          ),
          if (_weatherReports.isNotEmpty) ...[
            const SizedBox(height: 8),
            ..._weatherReports.take(3).map(_buildReportRow),
          ],
        ],
      ),
    );
  }

  Widget _buildReportRow(WeatherReport report) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(_reportIcon(report.type), color: Colors.amber, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '${report.type} • ${_formatReportTime(report.timestamp)}'
              '${report.note.isEmpty ? '' : ' • ${report.note}'}',
              style: TextStyle(color: Colors.grey.shade300, fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Future<void> _showReportDialog() async {
    var selectedType = 'Granizo';
    final noteController = TextEditingController();
    final report = await showDialog<WeatherReport>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, dialogSetState) => AlertDialog(
          backgroundColor: const Color(0xFF141B33),
          title: const Text('Registrar relato local'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedType,
                decoration: const InputDecoration(
                  labelText: 'O que foi observado?',
                  prefixIcon: Icon(Icons.visibility),
                ),
                items: const [
                  DropdownMenuItem(value: 'Granizo', child: Text('Granizo')),
                  DropdownMenuItem(
                    value: 'Vento destrutivo',
                    child: Text('Vento destrutivo'),
                  ),
                  DropdownMenuItem(
                    value: 'Possível tornado',
                    child: Text('Possível tornado'),
                  ),
                  DropdownMenuItem(
                    value: 'Alagamento',
                    child: Text('Alagamento'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) dialogSetState(() => selectedType = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                  hintText: 'Ex.: telhas danificadas, pedras grandes...',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'O relato será salvo localmente e não é uma confirmação oficial.',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final now = DateTime.now();
                Navigator.of(dialogContext).pop(
                  WeatherReport(
                    id: now.microsecondsSinceEpoch.toString(),
                    timestamp: now,
                    location: locationName.isNotEmpty ? locationName : city,
                    latitude: latitude,
                    longitude: longitude,
                    type: selectedType,
                    note: noteController.text.trim(),
                    source: 'Relato do usuário',
                  ),
                );
              },
              child: const Text('Salvar relato'),
            ),
          ],
        ),
      ),
    );
    noteController.dispose();
    if (report == null || !mounted) return;
    try {
      await _weatherPersistence.appendReport(report);
    } catch (error, stackTrace) {
      debugPrint('Falha ao salvar relato meteorológico: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar o relato.')),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _weatherReports = [report, ..._weatherReports].take(20).toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Relato salvo neste dispositivo.')),
    );
    if (_reportSyncSettings.isConfigured) {
      unawaited(_syncReports());
    }
  }

  IconData _reportIcon(String type) {
    return switch (type) {
      'Granizo' => Icons.grain,
      'Vento destrutivo' => Icons.air,
      'Possível tornado' => Icons.cyclone,
      _ => Icons.flood,
    };
  }

  String _formatReportTime(DateTime timestamp) {
    return '${timestamp.day.toString().padLeft(2, '0')}/'
        '${timestamp.month.toString().padLeft(2, '0')} '
        '${timestamp.hour.toString().padLeft(2, '0')}:'
        '${timestamp.minute.toString().padLeft(2, '0')}';
  }

  void _openRadarScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RadarScreen(
          latitude: latitude,
          longitude: longitude,
          locationName: locationName.isNotEmpty ? locationName : city,
          severeStormRisk: severeStormRisk,
          rotationPotential: rotationPotential,
          tornadoState: _tornadoAssessment.state,
        ),
      ),
    );
  }

  void _openTornadoSimulation() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TornadoSimulationScreen(
          currentPotential: rotationPotential,
          currentSevereRisk: severeStormRisk,
          currentGustSpeed: gustSpeed,
        ),
      ),
    );
  }

  void _showSafetyInstructions() {
    final isCritical = alertLevel >= 3;
    final isElevated = alertLevel >= 2;
    final isHardwareEmergency = hardwareTelemetry?.alert == 'EMERGENCIA';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF141B33),
        title: Row(
          children: [
            Icon(
              Icons.health_and_safety,
              color: isCritical
                  ? Colors.redAccent
                  : isElevated
                  ? Colors.orangeAccent
                  : Colors.greenAccent,
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Instruções da cápsula')),
          ],
        ),
        content: Text(
          isHardwareEmergency
              ? 'O E-STOP do VortexGuard foi acionado. A lógica do microcontrolador '
                    'permanece travada; reinicie o microcontrolador para retomar '
                    'a operação. Esta é uma parada didática por software.'
              : isCritical
              ? 'Procure imediatamente um cômodo interno, no piso mais baixo '
                    'possível, longe de janelas. Proteja a cabeça e acompanhe '
                    'as orientações oficiais. Ligue para a emergência apenas '
                    'se houver risco imediato ou pessoas feridas.'
              : isElevated
              ? 'Mantenha-se em local protegido, longe de janelas e objetos '
                    'soltos. Acompanhe os alertas oficiais e o radar. Não '
                    'confunda o potencial ambiental do app com confirmação de '
                    'tornado.'
              : 'Continue acompanhando as condições e mantenha o celular '
                    'carregado. Este painel é um apoio informativo; em uma '
                    'emergência, siga as autoridades locais.',
          style: TextStyle(color: Colors.grey.shade300, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  void _openEmergencyScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EmergencyScreen(
          locationName: locationName.isNotEmpty ? locationName : city,
          alertLevel: alertLevel,
          safetyAction: safetyAction,
          severeStormRisk: severeStormRisk,
          rotationPotential: rotationPotential,
          tornadoState: _tornadoAssessment.state,
          officialAlert: _hasOfficialTornadoAlert,
        ),
      ),
    );
  }

  bool get _hasOfficialTornadoAlert => officialAlerts.any(
    (alert) => alert.description.toLowerCase().contains("tornado"),
  );

  Widget _buildOfficialAlertRow(_OfficialAlert alert) {
    final color = alert.severity.toLowerCase().contains("grande")
        ? Colors.redAccent
        : alert.severity.toLowerCase().contains("perigo")
        ? Colors.orange
        : Colors.amber;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: color, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "${alert.description} • ${alert.severity} • ${alert.validUntil}",
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLcdPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF02180B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.greenAccent.withValues(alpha: 0.12),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "VG-CORE: STATUS [$alertLevel]",
            style: const TextStyle(
              color: Colors.lightGreenAccent,
              fontFamily: 'monospace',
              fontSize: 14,
              shadows: [Shadow(color: Colors.greenAccent, blurRadius: 6)],
            ),
          ),
          Text(
            "W:${windSpeed.toStringAsFixed(1)}k R:${rainRate.toStringAsFixed(1)}mm",
            style: const TextStyle(
              color: Colors.lightGreenAccent,
              fontFamily: 'monospace',
              fontSize: 14,
              shadows: [Shadow(color: Colors.greenAccent, blurRadius: 6)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.grey.shade500,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.5,
      ),
    );
  }

  int _getEvidenceScore() {
    if (!useRealApi || !hasLiveWeatherData || _isWeatherDataStale) return 0;
    var score = 45;
    if (hasPhysicalInputs) score += 30;
    if (hasPressureTrend) score += 15;
    if (comparisonStatus == "CONCORDANTES") {
      score += 10;
    } else if (comparisonStatus == "DIVERGENTES") {
      score -= 15;
    }
    if (latitude != null) score += 10;
    return score.clamp(0, 100);
  }

  String _getEvidenceLabel() {
    final score = _getEvidenceScore();
    if (!useRealApi) return "SIMULAÇÃO CONTROLADA";
    if (!hasLiveWeatherData) return "SEM DADOS CONFIRMADOS";
    if (_isWeatherDataStale) return "DADOS DESATUALIZADOS";
    if (apiStatus.startsWith("SEM CONEXÃO")) return "ÚLTIMA LEITURA PRESERVADA";
    if (score >= 85) return "COBERTURA FÍSICA BOA";
    if (comparisonStatus == "DIVERGENTES") {
      return "FONTES DIVERGENTES";
    }
    if (comparisonStatus == "CONCORDANTES") {
      return "FONTES CONCORDANTES";
    }
    if (score >= 60) return "COBERTURA PARCIAL";
    return "COBERTURA LIMITADA";
  }

  String get _operationalStatus {
    if (!useRealApi || !hasLiveWeatherData) return "SEM CONFIRMAÇÃO";
    if (_isWeatherDataStale) return "SEM CONFIRMAÇÃO";
    if (isFallbackWeatherSource || apiStatus.startsWith("SEM CONEXÃO")) {
      return "DEGRADADO";
    }
    return "AO VIVO";
  }

  Color get _operationalStatusColor {
    switch (_operationalStatus) {
      case "AO VIVO":
        return Colors.greenAccent;
      case "DEGRADADO":
        return Colors.amber;
      default:
        return Colors.redAccent;
    }
  }

  String _getUpdateAge() {
    if (lastWeatherUpdate == null) return "Nenhuma leitura confirmada";
    final age = DateTime.now().difference(lastWeatherUpdate!);
    if (age > _maxWeatherDataAge) {
      return "Desatualizado há ${age.inMinutes}min";
    }
    if (age.inSeconds < 60) return "Atualizado há ${age.inSeconds}s";
    return "Atualizado há ${age.inMinutes}min";
  }

  bool get _isWeatherDataStale {
    final update = lastWeatherUpdate;
    return !hasLiveWeatherData ||
        update == null ||
        DateTime.now().difference(update) > _maxWeatherDataAge;
  }

  Widget _buildEvidenceCard() {
    final score = _getEvidenceScore();
    final evidenceColor = score >= 85
        ? Colors.greenAccent
        : score >= 60
        ? Colors.amber
        : Colors.grey.shade500;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: evidenceColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check, color: evidenceColor, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "VORTEXGUARD • CAMADA DE EVIDÊNCIA",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                "$score%",
                style: TextStyle(
                  color: evidenceColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _operationalStatusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _operationalStatusColor.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _operationalStatus == "AO VIVO"
                      ? Icons.wifi
                      : Icons.warning_amber_rounded,
                  color: _operationalStatusColor,
                  size: 16,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _operationalStatus,
                    style: TextStyle(
                      color: _operationalStatusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                if (_operationalStatus == "DEGRADADO")
                  Text(
                    "fonte alternativa",
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 10),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _getEvidenceLabel(),
            style: TextStyle(
              color: evidenceColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _buildEvidenceRow(
            Icons.cloud_done,
            useRealApi
                ? "Fonte: $weatherDataSource"
                : "Fonte: cenário de simulação",
          ),
          _buildEvidenceRow(
            Icons.sensors,
            ecowittGatewayHost.isEmpty
                ? "Estação local: não configurada"
                : "Gateway Ecowitt configurado: $ecowittGatewayHost",
          ),
          _buildEvidenceRow(
            Icons.compare_arrows,
            comparisonSource.isEmpty
                ? "Comparação: fonte alternativa indisponível"
                : "Comparação: $comparisonStatus",
          ),
          _buildEvidenceRow(
            Icons.height,
            hasPhysicalInputs
                ? "Evidência: CAPE + vento em altitude"
                : "Evidência: dados verticais indisponíveis",
          ),
          _buildEvidenceRow(Icons.schedule, _getUpdateAge()),
          _buildEvidenceRow(Icons.map, "Escopo: $regionScope"),
          const SizedBox(height: 8),
          Text(
            "Esta pontuação mede cobertura dos dados, não a probabilidade de um tornado.",
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidenceRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade500),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  int _getConvergingSignals() {
    if (!hasPhysicalInputs) return 0;
    var signals = 0;
    if (rainRate >= 5) signals++;
    if (cape >= 800) signals++;
    if (verticalShear >= 12) signals++;
    if (hasPressureTrend && pressureTrend3h <= -1.5) signals++;
    if (windSpeed >= 30 || gustSpeed >= 45) signals++;
    return signals;
  }

  String _getOperationalStatus(int signals) {
    if (signals >= 4) return "OBSERVAÇÃO PRIORITÁRIA";
    if (signals >= 3) return "MONITORAMENTO ATIVO";
    if (signals >= 2) return "ATENÇÃO PREVENTIVA";
    return "MONITORAMENTO DE ROTINA";
  }

  String _getOperationalGuidance(int signals) {
    if (signals >= 4) {
      return "Consulte alertas oficiais e identifique um local protegido agora.";
    }
    if (signals >= 3) {
      return "Mantenha o radar aberto e acompanhe atualizações oficiais.";
    }
    if (signals >= 2) {
      return "Continue observando a evolução das condições atmosféricas.";
    }
    return "Nenhuma ação especial indicada pelos sinais disponíveis.";
  }

  Widget _buildConvergenceCard() {
    final signals = _getConvergingSignals();
    final statusColor = signals >= 4
        ? Colors.redAccent
        : signals >= 3
        ? Colors.orange
        : signals >= 2
        ? Colors.amber
        : Colors.green;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hub, color: statusColor, size: 21),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "MATRIZ DE CONVERGÊNCIA",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Text(
                "$signals/5",
                style: TextStyle(
                  color: statusColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(
              5,
              (index) => Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(right: index == 4 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: index < signals
                        ? statusColor
                        : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _getOperationalStatus(signals),
            style: TextStyle(
              color: statusColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _getOperationalGuidance(signals),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            "Sinais: precipitação, CAPE, cisalhamento, pressão e vento.",
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _monitorMetric(String label, String value) {
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 9),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _build24HourMonitorCard() {
    final summary = ClimateMonitorService.summarize(_climateSamples24h);
    final status = summary.sampleCount == 0
        ? 'Monitoramento aguardando dados'
        : '${summary.sampleCount} leituras nas últimas 24 horas';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF22D3EE).withValues(alpha: 0.34),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.schedule, color: Color(0xFF22D3EE), size: 21),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'MONITORAMENTO DAS ÚLTIMAS 24 HORAS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            status,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _monitorMetric(
                'Temperatura',
                summary.minimumTemperature == null
                    ? '—'
                    : '${summary.minimumTemperature!.toStringAsFixed(1)}–'
                          '${summary.maximumTemperature!.toStringAsFixed(1)} °C',
              ),
              _monitorMetric(
                'Pressão',
                summary.minimumPressure == null
                    ? '—'
                    : '${summary.minimumPressure!.toStringAsFixed(1)}–'
                          '${summary.maximumPressure!.toStringAsFixed(1)} hPa',
              ),
              _monitorMetric(
                'Vento máximo',
                summary.maximumWindSpeed == null
                    ? '—'
                    : '${summary.maximumWindSpeed!.toStringAsFixed(1)} km/h',
              ),
              _monitorMetric(
                'Rajada máxima',
                summary.maximumGustSpeed == null
                    ? '—'
                    : '${summary.maximumGustSpeed!.toStringAsFixed(1)} km/h',
              ),
              _monitorMetric(
                'Chuva por leituras',
                summary.totalRain.toStringAsFixed(1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          _buildModeChip(
            "SIMULAÇÃO",
            Icons.science,
            !useRealApi,
            () => _setMode(false),
          ),
          _buildModeChip(
            "API REAL",
            Icons.cloud,
            useRealApi,
            () => _setMode(true),
          ),
        ],
      ),
    );
  }

  Widget _buildModeChip(
    String label,
    IconData icon,
    bool active,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: active
                ? const LinearGradient(
                    colors: [Color(0xFF4F8CFF), Color(0xFF22D3EE)],
                  )
                : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (active && useRealApi && apiLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                Icon(
                  icon,
                  size: 16,
                  color: active ? Colors.white : Colors.grey.shade500,
                ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: active ? Colors.white : Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRotationCard() {
    final tColor = _getRotationColor();
    final showRealRotationAnimation =
        useRealApi &&
        !_isWeatherDataStale &&
        hasPhysicalInputs &&
        _tornadoAssessment.state == 'AÇÃO IMEDIATA';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tColor.withValues(alpha: 0.18),
            const Color(0xFF141B33).withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(color: tColor.withValues(alpha: 0.2), blurRadius: 24),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedScale(
                scale: showRealRotationAnimation ? 1.18 : 1.0,
                duration: const Duration(milliseconds: 350),
                child: RotationTransition(
                  turns: showRealRotationAnimation
                      ? _spinController
                      : const AlwaysStoppedAnimation<double>(0),
                  child: Icon(Icons.cyclone, color: tColor, size: 26),
                ),
              ),
              if (showRealRotationAnimation) ...[
                const SizedBox(width: 6),
                FadeTransition(
                  opacity: Tween(
                    begin: 0.35,
                    end: 1.0,
                  ).animate(_pulseController),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Text(
                "SENTINELA DE TORNADO",
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              if (latitude != null)
                Icon(Icons.gps_fixed, color: Colors.grey.shade500, size: 14),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: rotationPotential),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: CircularProgressIndicator(
                          value: v / 100,
                          strokeWidth: 9,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Colors.white.withValues(alpha: 0.07),
                          valueColor: AlwaysStoppedAnimation(tColor),
                        ),
                      ),
                      Text(
                        "${v.toStringAsFixed(0)}%",
                        style: TextStyle(
                          color: tColor,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "POTENCIAL AMBIENTAL",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getRotationLabel(),
                      style: TextStyle(
                        color: tColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_tornadoAssessment.state} • '
                      '${_tornadoAssessment.persistence} leituras persistentes',
                      style: TextStyle(
                        color: tColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Consistência do sinal: '
                      '${_tornadoAssessment.signalConfidence.toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tColor.withValues(alpha: 0.6)),
                ),
                child: Column(
                  children: [
                    Text(
                      "FAIXA KM/H",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 9,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      gustRange,
                      style: TextStyle(
                        color: tColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: rotationPotential / 100,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.07),
              valueColor: AlwaysStoppedAnimation(tColor),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            gustRange == "—"
                ? "Faixa de rajada: abaixo de 105 km/h"
                : "Faixa de rajada observada: ${gustSpeed.toStringAsFixed(0)} km/h",
            style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: _tornadoEvidenceColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _tornadoEvidenceColor.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _hasOfficialTornadoAlert
                      ? Icons.warning_rounded
                      : Icons.radar_outlined,
                  color: _tornadoEvidenceColor,
                  size: 16,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '${_tornadoEvidence.level} • '
                    '${_tornadoEvidence.score.toStringAsFixed(0)} pontos\n'
                    '${_tornadoEvidence.summary}',
                    style: TextStyle(
                      color: _tornadoEvidenceColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.speed, size: 15, color: tColor),
              const SizedBox(width: 6),
              Text(
                "Categoria de vento compatível: ",
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
              ),
              Expanded(
                child: Text(
                  _getEstimatedTornadoCategory(),
                  style: TextStyle(
                    color: tColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.analytics_outlined, size: 15, color: tColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Probabilidade indicativa: '
                  '${_getIndicativeTornadoProbability()}',
                  style: TextStyle(
                    color: tColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "O índice combina ambiente, cisalhamento, instabilidade e rajadas. "
            "Ele não é uma probabilidade calibrada e não detecta rotação sozinho. "
            "Não existe uma porcentagem de certeza sem confirmação oficial, radar Doppler ou observação treinada. "
            "A confirmação exige radar Doppler, observação em campo ou órgão oficial.",
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openTornadoSimulation,
            icon: const Icon(Icons.timeline),
            label: const Text('ABRIR SIMULAÇÃO DE FORMAÇÃO'),
          ),
        ],
      ),
    );
  }

  Widget _buildSevereStormCard() {
    final riskColor = _getSevereStormColor();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: riskColor.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(color: riskColor.withValues(alpha: 0.15), blurRadius: 20),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: CircularProgressIndicator(
                    value: severeStormRisk / 100,
                    strokeWidth: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.07),
                    valueColor: AlwaysStoppedAnimation(riskColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      severeStormRisk.toStringAsFixed(0),
                      style: TextStyle(
                        color: riskColor,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      "%",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "ÍNDICE DE TEMPESTADE SEVERA",
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getSevereStormLabel(),
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                _buildRiskRow(
                  Icons.compress,
                  "${hasPressureTrend ? "Tendência 3h: ${pressureTrend3h >= 0 ? '+' : ''}${pressureTrend3h.toStringAsFixed(1)} hPa" : "Tendência 3h: dados insuficientes"} "
                  "($pressureReference)",
                ),
                _buildRiskRow(
                  Icons.compare_arrows,
                  "Cisalhamento 10-80 m: ${verticalShear.toStringAsFixed(1)} km/h",
                ),
                _buildRiskRow(
                  Icons.thunderstorm,
                  "CAPE: ${cape.toStringAsFixed(0)} J/kg",
                ),
                _buildRiskRow(
                  Icons.water_drop_outlined,
                  "Spread T/Td: ${(temperature - dewPoint).toStringAsFixed(1)} °C",
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 12, color: Colors.grey.shade500),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStormButton() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: isStormActive
              ? [const Color(0xFFFF5252), const Color(0xFFB71C1C)]
              : [const Color(0xFF4F8CFF), const Color(0xFF22D3EE)],
        ),
        boxShadow: [
          BoxShadow(
            color: (isStormActive ? Colors.redAccent : const Color(0xFF4F8CFF))
                .withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              isStormActive = !isStormActive;
              apiStatus = isStormActive
                  ? "SIMULAÇÃO • TEMPESTADE INJETADA"
                  : "SIMULAÇÃO • CENÁRIO CALMO";
            });
            _updatePhysics();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isStormActive ? Icons.thunderstorm : Icons.play_arrow_rounded,
                  color: Colors.white,
                ),
                const SizedBox(width: 10),
                Text(
                  isStormActive
                      ? "DESATIVAR TEMPESTADE"
                      : "INJETAR TEMPESTADE SIMULADA",
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSensorCard(
    String title,
    double value,
    String unit,
    IconData icon,
    Color accentColor,
    List<double>? history,
    double historyMax,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accentColor.withValues(alpha: 0.35),
                      accentColor.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(icon, color: accentColor, size: 16),
              ),
            ],
          ),
          const Spacer(),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(
                  text: " $unit",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (history != null && history.length > 1)
            SizedBox(
              height: 26,
              width: double.infinity,
              child: CustomPaint(
                painter: _SparklinePainter(history, accentColor, historyMax),
              ),
            )
          else
            LinearProgressIndicator(
              value: (value % 100) / 100,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation(accentColor),
              minHeight: 3,
              borderRadius: BorderRadius.circular(4),
            ),
        ],
      ),
    );
  }
}

class TornadoSimulationScreen extends StatefulWidget {
  const TornadoSimulationScreen({
    super.key,
    required this.currentPotential,
    required this.currentSevereRisk,
    required this.currentGustSpeed,
  });

  final double currentPotential;
  final double currentSevereRisk;
  final double currentGustSpeed;

  @override
  State<TornadoSimulationScreen> createState() =>
      _TornadoSimulationScreenState();
}

class _TornadoSimulationScreenState extends State<TornadoSimulationScreen> {
  late TornadoScenario _scenario;
  Timer? _timer;
  int _minute = 0;

  @override
  void initState() {
    super.initState();
    _scenario = TornadoScenario.presets[1];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  TornadoSimulationStep get _step =>
      TornadoSimulation.evaluate(_scenario, _minute);

  Color get _stepColor {
    if (_step.formationWindow) return Colors.redAccent;
    if (_step.environmentalPotential >= 50) return Colors.orangeAccent;
    if (_step.environmentalPotential >= 25) return Colors.amber;
    return Colors.cyanAccent;
  }

  void _togglePlayback() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
      setState(() {});
      return;
    }
    _timer = Timer.periodic(const Duration(milliseconds: 650), (_) {
      if (!mounted) return;
      if (_minute >= 120) {
        _timer?.cancel();
        _timer = null;
        setState(() {});
        return;
      }
      setState(() => _minute += 5);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SIMULADOR DE FORMAÇÃO'),
        actions: [
          IconButton(
            tooltip: 'Reiniciar simulação',
            onPressed: () {
              _timer?.cancel();
              _timer = null;
              setState(() => _minute = 0);
            },
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          _simulationNotice(),
          const SizedBox(height: 12),
          _scenarioSelector(),
          const SizedBox(height: 12),
          _currentReadingCard(),
          const SizedBox(height: 12),
          _simulationResultCard(),
          const SizedBox(height: 12),
          _timelineCard(),
          const SizedBox(height: 12),
          _ingredientsCard(),
          const SizedBox(height: 12),
          _simulationLimitsCard(),
        ],
      ),
    );
  }

  Widget _simulationNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1D2949),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.science, color: Colors.cyanAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'LABORATÓRIO EXPERIMENTAL • Esta tela simula uma evolução '
              'meteorológica. Não é uma previsão operacional nem substitui '
              'alertas oficiais.',
              style: TextStyle(color: Colors.grey.shade300, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scenarioSelector() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CENÁRIO METEOROLÓGICO',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<TornadoScenarioType>(
            initialValue: _scenario.type,
            decoration: const InputDecoration(
              labelText: 'Escolha uma evolução para simular',
              prefixIcon: Icon(Icons.cloud),
            ),
            items: TornadoScenario.presets
                .map(
                  (scenario) => DropdownMenuItem(
                    value: scenario.type,
                    child: Text(scenario.title),
                  ),
                )
                .toList(),
            onChanged: (type) {
              final selected = TornadoScenario.presets.firstWhere(
                (scenario) => scenario.type == type,
              );
              setState(() {
                _scenario = selected;
                _minute = 0;
              });
            },
          ),
          const SizedBox(height: 8),
          Text(
            _scenario.description,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _currentReadingCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LEITURA ATUAL DO APP',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metric(
                'Potencial',
                '${widget.currentPotential.toStringAsFixed(0)}%',
              ),
              _metric(
                'Risco severo',
                '${widget.currentSevereRisk.toStringAsFixed(0)}%',
              ),
              _metric(
                'Rajada',
                '${widget.currentGustSpeed.toStringAsFixed(0)} km/h',
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'A leitura atual é separada da simulação para não misturar '
            'observação real com cenário hipotético.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _simulationResultCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _stepColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _stepColor.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cyclone, color: _stepColor, size: 25),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _step.stage,
                  style: TextStyle(
                    color: _stepColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                'T+$_minute min',
                style: TextStyle(color: Colors.grey.shade400),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: _step.environmentalPotential / 100,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(9),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation(_stepColor),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${_step.environmentalPotential.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: _stepColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metric(
                'Ambiente',
                '${_step.environmentScore.toStringAsFixed(0)}%',
              ),
              _metric(
                'Organização',
                '${_step.organizationScore.toStringAsFixed(0)}%',
              ),
              _metric(
                'Rotação 0–1 km',
                '${_step.lowLevelRotationScore.toStringAsFixed(0)}%',
              ),
              _metric('Incerteza', '${_step.uncertainty.toStringAsFixed(0)}%'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _step.summary,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _step.recommendation,
            style: TextStyle(color: Colors.grey.shade300, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Text(
            _step.observationLevel,
            style: TextStyle(
              color: _stepColor,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _step.windowStartMinute == null
                ? 'Janela experimental: não identificada neste cenário'
                : 'Janela experimental estimada: T+${_step.windowStartMinute} '
                      'a T+${_step.windowEndMinute} min',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _timelineCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'EVOLUÇÃO MINUTO A MINUTO',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ),
              IconButton(
                tooltip: _timer == null ? 'Reproduzir' : 'Pausar',
                onPressed: _togglePlayback,
                icon: Icon(_timer == null ? Icons.play_arrow : Icons.pause),
              ),
            ],
          ),
          Slider(
            value: _minute.toDouble(),
            min: 0,
            max: 120,
            divisions: 24,
            label: 'T+$_minute min',
            onChanged: (value) {
              _timer?.cancel();
              _timer = null;
              setState(() => _minute = value.round());
            },
          ),
          Text(
            'A linha do tempo é uma hipótese de evolução, não uma previsão '
            'com horário garantido.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [0, 30, 60, 90, 120]
                .map(
                  (minute) => InkWell(
                    onTap: () => setState(() => _minute = minute),
                    child: Text(
                      'T+$minute',
                      style: TextStyle(
                        color: minute == _minute
                            ? _stepColor
                            : Colors.grey.shade500,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _ingredientsCard() {
    final values = <String, double>{
      'CAPE': (_scenario.cape / 2500).clamp(0.0, 1.0),
      'Cisalhamento': (_scenario.deepLayerShear / 30).clamp(0.0, 1.0),
      'SRH 0–1 km': (_scenario.srh01 / 250).clamp(0.0, 1.0),
      'Umidade': _scenario.moisture / 100,
      'Baixo LCL': (1 - _scenario.lcl / 2000).clamp(0.0, 1.0),
      'Organização': _scenario.stormOrganization / 100,
      'Tendência elétrica': _scenario.lightningTrend / 100,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'INGREDIENTES ACOMPANHADOS',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
          const SizedBox(height: 10),
          ...values.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: entry.value.clamp(0.0, 1.0),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(6),
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation(
                        entry.value >= 0.7
                            ? Colors.orangeAccent
                            : Colors.cyanAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${(entry.value * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _simulationLimitsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Text(
        'O simulador não usa dark web, dados secretos ou fontes não verificáveis. '
        'Ele representa conceitos usados em pesquisa: CAPE, cisalhamento, SRH, '
        'LCL, umidade, organização da tempestade e atividade elétrica. Para '
        'previsão real ainda seriam necessários radar Doppler, satélite, '
        'relâmpagos, rastreamento de célula e validação histórica brasileira.',
        style: TextStyle(
          color: Colors.grey.shade400,
          fontSize: 11,
          height: 1.35,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: const Color(0xFF141B33),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
    );
  }

  Widget _metric(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$label\n$value', style: const TextStyle(fontSize: 11)),
    );
  }
}

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({
    super.key,
    required this.locationName,
    required this.alertLevel,
    required this.safetyAction,
    required this.severeStormRisk,
    required this.rotationPotential,
    required this.tornadoState,
    required this.officialAlert,
  });

  final String locationName;
  final int alertLevel;
  final String safetyAction;
  final double severeStormRisk;
  final double rotationPotential;
  final String tornadoState;
  final bool officialAlert;

  Color get _color {
    if (alertLevel >= 3 || officialAlert) return Colors.redAccent;
    if (alertLevel >= 2) return Colors.orangeAccent;
    if (alertLevel == 1) return Colors.amber;
    return Colors.greenAccent;
  }

  @override
  Widget build(BuildContext context) {
    final critical = alertLevel >= 2 || officialAlert;
    return Scaffold(
      appBar: AppBar(
        title: const Text('CENTRAL DE EMERGÊNCIA'),
        backgroundColor: _color.withValues(alpha: 0.12),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _color.withValues(alpha: 0.55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        critical
                            ? Icons.warning_rounded
                            : Icons.health_and_safety,
                        color: _color,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          critical ? 'AÇÃO RECOMENDADA' : 'MONITORAMENTO',
                          style: TextStyle(
                            color: _color,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    safetyAction,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$locationName • nível $alertLevel • '
                    'risco severo ${severeStormRisk.toStringAsFixed(0)}%',
                    style: TextStyle(color: Colors.grey.shade300),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Sentinela: $tornadoState • potencial ambiental '
                    '${rotationPotential.toStringAsFixed(0)}%',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _EmergencySection(
              title: 'Se houver vento extremo ou tornado',
              icon: Icons.home,
              color: _color,
              children: const [
                'Entre em um cômodo interno, longe de janelas e portas de vidro.',
                'Prefira o piso mais baixo possível; proteja cabeça e pescoço.',
                'Não tente observar ou atravessar a tempestade para filmar.',
                'Siga alertas da Defesa Civil e não abandone o abrigo antes da liberação.',
              ],
            ),
            const SizedBox(height: 12),
            _EmergencySection(
              title: 'Telefones de emergência no Brasil',
              icon: Icons.phone,
              color: Colors.cyanAccent,
              children: const [
                '193 • Corpo de Bombeiros',
                '199 • Defesa Civil',
                '192 • SAMU',
                '190 • Polícia Militar',
              ],
            ),
            const SizedBox(height: 12),
            _EmergencySection(
              title: 'Limite do aplicativo',
              icon: Icons.info_outline,
              color: Colors.grey.shade400,
              children: [
                officialAlert
                    ? 'Existe uma menção oficial a tornado entre os alertas recebidos.'
                    : 'Este app não confirma tornado sem radar Doppler, observação '
                          'em campo ou órgão oficial.',
                'Se houver risco imediato, ligue para o serviço adequado mesmo '
                    'que o app esteja sem internet.',
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  const ClipboardData(text: '193 Bombeiros | 199 Defesa Civil'),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Telefones copiados para a área de transferência.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copiar telefones de emergência'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencySection extends StatelessWidget {
  const _EmergencySection({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF141B33),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                '• $text',
                style: TextStyle(color: Colors.grey.shade300, height: 1.25),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RadarScreen extends StatefulWidget {
  const RadarScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.severeStormRisk,
    required this.rotationPotential,
    required this.tornadoState,
  });

  final double? latitude;
  final double? longitude;
  final String locationName;
  final double severeStormRisk;
  final double rotationPotential;
  final String tornadoState;

  @override
  State<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  late Future<_RadarTimeline> _radarFuture;
  Timer? _refreshTimer;
  Timer? _animationTimer;
  final ValueNotifier<int> _frameIndex = ValueNotifier<int>(0);
  final fmap.MapController _mapController = fmap.MapController();
  late final http.Client _baseMapHttpClient;
  late final http.Client _radarHttpClient;
  late final http.Client _weatherHttpClient;
  late final fmap.NetworkTileProvider _baseMapTileProvider;
  late final fmap.NetworkTileProvider _radarTileProvider;
  bool _radarVisible = true;
  bool _citiesVisible = true;
  bool _isPlaying = false;
  bool _controlsExpanded = true;
  bool _immersiveMode = false;
  double _radarOpacity = 0.72;
  _RadarProduct _radarProduct = _RadarProduct.standard;
  _SatelliteProduct _satelliteProduct = _SatelliteProduct.infrared;
  Duration _animationDuration = const Duration(seconds: 3);
  _MapLayer _selectedLayer = _MapLayer.radar;
  late Future<_MapWeather> _mapWeatherFuture;
  _RadarTimeline? _loadedTimeline;
  DateTime? _lastRadarUpdate;
  bool _radarLoading = true;
  String? _radarErrorMessage;
  bool _weatherLoading = true;
  String? _weatherErrorMessage;
  int _radarRequestId = 0;
  int _weatherRequestId = 0;

  Color get _trackingColor {
    if (widget.tornadoState == 'AÇÃO IMEDIATA') return Colors.redAccent;
    if (widget.rotationPotential >= 50) return Colors.orangeAccent;
    return Colors.cyanAccent;
  }

  static const _monitoredCities = <(String, double, double)>[
    // Brasil - Sul
    ('Porto Alegre', -30.0346, -51.2177),
    ('Caxias do Sul', -29.1678, -51.1794),
    ('Passo Fundo', -28.2628, -52.4068),
    ('Santa Maria', -29.6868, -53.8149),
    ('Pelotas', -31.7654, -52.3376),
    ('Rio Grande', -32.0354, -52.0986),
    ('Lages', -27.8162, -50.3261),
    ('Florianopolis', -27.5954, -48.5480),
    ('Joinville', -26.3044, -48.8456),
    ('Chapeco', -27.1004, -52.6152),
    ('Curitiba', -25.4284, -49.2733),
    ('Londrina', -23.3045, -51.1696),
    ('Cascavel', -24.9573, -53.4591),
    ('Maringa', -23.4205, -51.9331),

    // Brasil - Sudeste e Centro-Oeste
    ('São Paulo', -23.5505, -46.6333),
    ('Campinas', -22.9099, -47.0626),
    ('Belo Horizonte', -19.9191, -43.9387),
    ('Rio de Janeiro', -22.9068, -43.1729),
    ('Brasília', -15.7939, -47.8828),
    ('Goiânia', -16.6869, -49.2648),
    ('Campo Grande', -20.4697, -54.6201),
    ('Uberlândia', -18.9186, -48.2772),

    // Brasil - Norte e Nordeste
    ('Manaus', -3.1190, -60.0217),
    ('Belém', -1.4558, -48.5044),
    ('Palmas', -10.1844, -48.3336),
    ('Fortaleza', -3.7172, -38.5433),
    ('Recife', -8.0476, -34.8770),
    ('Salvador', -12.9714, -38.5014),

    // Outras cidades monitoradas
    ('Buenos Aires', -34.6037, -58.3816),
    ('Montevidéu', -34.9011, -56.1645),
    ('Oklahoma City', 35.4676, -97.5164),
    ('Denver', 39.7392, -104.9903),
    ('Dallas', 32.7767, -96.7970),
    ('Chicago', 41.8781, -87.6298),
    ('Nova York', 40.7128, -74.0060),
    ('Londres', 51.5072, -0.1276),
    ('Paris', 48.8566, 2.3522),
    ('Tóquio', 35.6762, 139.6503),
    ('Blumenau', -26.9154, -49.0709),
    ('Ponta Grossa', -25.0950, -50.1619),
    ('Francisco Beltrão', -26.0811, -53.0551),
  ];

  ll.LatLng get _center =>
      ll.LatLng(widget.latitude ?? -23.55, widget.longitude ?? -46.63);

  @override
  void initState() {
    super.initState();
    _baseMapHttpClient = http.Client();
    _radarHttpClient = http.Client();
    _weatherHttpClient = http.Client();
    _baseMapTileProvider = fmap.NetworkTileProvider(
      httpClient: _baseMapHttpClient,
      headers: {'User-Agent': 'VortexGuard/1.0'},
      silenceExceptions: true,
      attemptDecodeOfHttpErrorResponses: false,
    );
    _radarTileProvider = fmap.NetworkTileProvider(
      httpClient: _radarHttpClient,
      headers: {'User-Agent': 'VortexGuard/1.0'},
      silenceExceptions: true,
      attemptDecodeOfHttpErrorResponses: false,
    );
    _radarFuture = _loadRadarFrame();
    _observeRadarFuture(_radarFuture, _radarRequestId);
    _mapWeatherFuture = _loadMapWeather();
    _observeWeatherFuture(_mapWeatherFuture, _weatherRequestId);
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 10),
      (_) => _refreshRadar(),
    );
    _startAnimationTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _animationTimer?.cancel();
    _frameIndex.dispose();
    _baseMapHttpClient.close();
    _radarHttpClient.close();
    _weatherHttpClient.close();
    super.dispose();
  }

  void _refreshRadar() {
    if (!mounted || _radarLoading) return;
    final requestId = ++_radarRequestId;
    final radarFuture = _loadRadarFrame();
    setState(() {
      _frameIndex.value = 0;
      _radarLoading = true;
      _radarErrorMessage = null;
      _radarFuture = radarFuture;
    });
    _observeRadarFuture(radarFuture, requestId);
    _refreshWeather(force: true);
  }

  void _observeRadarFuture(Future<_RadarTimeline> future, int requestId) {
    future.then<void>(
      (timeline) {
        if (!mounted || requestId != _radarRequestId) return;
        setState(() {
          _loadedTimeline = timeline;
          _radarLoading = false;
          _radarErrorMessage = null;
          _lastRadarUpdate = DateTime.now();
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted || requestId != _radarRequestId) return;
        debugPrint('Falha ao atualizar o radar: $error');
        setState(() {
          _radarLoading = false;
          _radarErrorMessage =
              'Não foi possível atualizar o radar. '
              'O último frame disponível continua visível.';
        });
      },
    );
  }

  void _refreshWeather({bool force = false}) {
    if (!mounted || (_weatherLoading && !force)) return;
    final requestId = ++_weatherRequestId;
    final weatherFuture = _loadMapWeather();
    setState(() {
      _weatherLoading = true;
      _weatherErrorMessage = null;
      _mapWeatherFuture = weatherFuture;
    });
    _observeWeatherFuture(weatherFuture, requestId);
  }

  void _observeWeatherFuture(Future<_MapWeather> future, int requestId) {
    future.then<void>(
      (_) {
        if (!mounted || requestId != _weatherRequestId) return;
        setState(() {
          _weatherLoading = false;
          _weatherErrorMessage = null;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted || requestId != _weatherRequestId) return;
        debugPrint('Falha ao atualizar os dados meteorológicos: $error');
        setState(() {
          _weatherLoading = false;
          _weatherErrorMessage =
              'Dados meteorológicos temporariamente indisponíveis.';
        });
      },
    );
  }

  Future<_MapWeather> _loadMapWeather() async {
    final latitude = widget.latitude ?? -23.55;
    final longitude = widget.longitude ?? -46.63;
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$latitude&longitude=$longitude'
      '&current=temperature_2m,apparent_temperature,relative_humidity_2m,'
      'dew_point_2m,surface_pressure,wind_speed_10m,wind_gusts_10m,'
      'wind_direction_10m,precipitation,rain,showers,snowfall,weather_code,'
      'cloud_cover,visibility'
      '&hourly=temperature_2m,precipitation_probability,precipitation,'
      'surface_pressure,weather_code'
      '&past_days=1&forecast_days=2'
      '&timezone=auto',
    );
    final response = await _weatherHttpClient
        .get(uri)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw StateError(
        'Dados da camada indisponíveis (${response.statusCode})',
      );
    }
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final current = payload['current'] as Map<String, dynamic>?;
    if (current == null) {
      throw const FormatException('Resposta meteorológica sem dados atuais');
    }
    double number(String key) {
      final value = current[key];
      if (value is! num) {
        throw FormatException('Campo meteorológico inválido: $key');
      }
      return value.toDouble();
    }

    double optionalNumber(String key) {
      final value = current[key];
      return value is num ? value.toDouble() : 0;
    }

    final apiTime = current['time'] as String?;
    final currentTime = DateTime.tryParse(apiTime ?? '') ?? DateTime.now();
    final hourly = payload['hourly'] as Map<String, dynamic>?;
    final hourlyTimes = (hourly?['time'] as List?)
        ?.whereType<String>()
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .toList();
    final currentHourIndex = _nearestTimeIndex(hourlyTimes, currentTime);
    final hourlyLength = hourlyTimes?.length ?? 0;

    double hourlyNumber(String key, int index) {
      final values = hourly?[key] as List?;
      final value = values != null && index < values.length
          ? values[index]
          : null;
      return value is num ? value.toDouble() : 0;
    }

    final nextHourIndex =
        currentHourIndex != null && currentHourIndex + 1 < hourlyLength
        ? currentHourIndex + 1
        : null;
    final previousPressure = currentHourIndex == null || currentHourIndex == 0
        ? null
        : hourlyNumber('surface_pressure', currentHourIndex - 1);
    final pressureChange = previousPressure == null
        ? null
        : number('surface_pressure') - previousPressure;

    return _MapWeather(
      temperature: number('temperature_2m'),
      apparentTemperature: number('apparent_temperature'),
      humidity: number('relative_humidity_2m'),
      dewPoint: number('dew_point_2m'),
      pressure: number('surface_pressure'),
      windSpeed: number('wind_speed_10m'),
      gustSpeed: number('wind_gusts_10m'),
      windDirection: number('wind_direction_10m'),
      precipitation: number('precipitation'),
      rain: optionalNumber('rain'),
      showers: optionalNumber('showers'),
      snowfall: optionalNumber('snowfall'),
      weatherCode: number('weather_code').round(),
      cloudCover: number('cloud_cover'),
      visibility: number('visibility'),
      nextHourTemperature: nextHourIndex == null
          ? number('temperature_2m')
          : hourlyNumber('temperature_2m', nextHourIndex),
      nextHourProbability: nextHourIndex == null
          ? 0
          : hourlyNumber('precipitation_probability', nextHourIndex),
      nextHourPrecipitation: nextHourIndex == null
          ? 0
          : hourlyNumber('precipitation', nextHourIndex),
      pressureChange: pressureChange,
      updatedAt: currentTime.toLocal(),
    );
  }

  int? _nearestTimeIndex(List<DateTime>? times, DateTime target) {
    if (times == null || times.isEmpty) return null;
    var nearestIndex = 0;
    var nearestDistance = times.first.difference(target).abs();
    for (var index = 1; index < times.length; index++) {
      final distance = times[index].difference(target).abs();
      if (distance < nearestDistance) {
        nearestIndex = index;
        nearestDistance = distance;
      }
    }
    return nearestIndex;
  }

  Future<_RadarTimeline> _loadRadarFrame() async {
    final response = await _radarHttpClient
        .get(
          Uri.parse(
            'https://api.rainviewer.com/public/weather-maps.json'
            '?_=${DateTime.now().millisecondsSinceEpoch}',
          ),
          headers: const {
            'Cache-Control': 'no-cache',
            'Pragma': 'no-cache',
            'User-Agent': 'VortexGuard/1.0',
          },
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw StateError("Radar indisponível (${response.statusCode})");
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final radar = payload['radar'] as Map<String, dynamic>?;
    final past = radar?['past'] as List? ?? const [];
    final nowcast = radar?['nowcast'] as List? ?? const [];
    if (radar == null || past.isEmpty) {
      throw StateError("Nenhuma imagem de radar disponível");
    }

    final host =
        payload['host'] as String? ??
        radar['host'] as String? ??
        'https://tilecache.rainviewer.com';

    _RadarFrame? parseFrame(
      Map<String, dynamic> frame, {
      required bool isNowcast,
    }) {
      final path = frame['path'] as String?;
      final timestamp = (frame['time'] as num?)?.toInt();
      if (path == null || timestamp == null) return null;
      return _RadarFrame(
        tileUrl: '$host$path/256/{z}/{x}/{y}/2/${_radarProduct.tileSuffix}.png',
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          timestamp * 1000,
          isUtc: true,
        ).toLocal(),
        isNowcast: isNowcast,
      );
    }

    final pastFrames = past
        .whereType<Map<String, dynamic>>()
        .map((frame) => parseFrame(frame, isNowcast: false))
        .whereType<_RadarFrame>()
        .toList();
    final nowcastFrames = nowcast
        .whereType<Map<String, dynamic>>()
        .map((frame) => parseFrame(frame, isNowcast: true))
        .whereType<_RadarFrame>()
        .toList();
    pastFrames.sort(
      (first, second) => first.timestamp.compareTo(second.timestamp),
    );
    nowcastFrames.sort(
      (first, second) => first.timestamp.compareTo(second.timestamp),
    );
    final frames = [
      ...pastFrames.skip(max(0, pastFrames.length - 12)),
      ...nowcastFrames.take(6),
    ];
    if (frames.isEmpty) {
      throw StateError("Resposta de radar incompleta");
    }
    frames.sort((first, second) => first.timestamp.compareTo(second.timestamp));
    return _RadarTimeline(frames: frames);
  }

  void _zoomBy(double delta) {
    final currentZoom = _mapController.camera.zoom;
    final nextZoom = (currentZoom + delta).clamp(3.0, 10.0);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  Widget _mapButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: const Color(0xEE141B33),
      borderRadius: BorderRadius.circular(10),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }

  Widget _mapToggle({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: selected ? const Color(0xEE1C6E88) : const Color(0xEE141B33),
      borderRadius: BorderRadius.circular(10),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }

  Widget _statusChip({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatFrameAge(_RadarFrame frame) {
    final difference = frame.timestamp.difference(DateTime.now());
    final minutes = difference.inMinutes.abs();
    if (minutes < 1) return 'agora';
    if (frame.isNowcast) return 'em $minutes min';
    return 'há $minutes min';
  }

  void _toggleImmersiveMode() {
    setState(() {
      _immersiveMode = !_immersiveMode;
      if (_immersiveMode) _controlsExpanded = false;
    });
  }

  void _startAnimationTimer() {
    _animationTimer?.cancel();
    _animationTimer = Timer.periodic(_animationDuration, (_) {
      if (mounted &&
          _isPlaying &&
          (_radarVisible || _selectedLayer == _MapLayer.satellite)) {
        _frameIndex.value++;
      }
    });
  }

  void _setAnimationDuration(Duration duration) {
    setState(() => _animationDuration = duration);
    _startAnimationTimer();
  }

  void _selectFrame(int value) {
    _isPlaying = false;
    _frameIndex.value = value;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _immersiveMode
          ? null
          : AppBar(
              title: const Text("RADAR METEOROLÓGICO"),
              actions: [
                IconButton(
                  tooltip: 'Abrir Mapa de Evidências',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MapEvidencePanel()),
                  ),
                  icon: const Icon(Icons.fact_check_outlined),
                ),
                IconButton(
                  tooltip: "Modo imersivo",
                  onPressed: _toggleImmersiveMode,
                  icon: const Icon(Icons.fullscreen),
                ),
                IconButton(
                  tooltip: "Atualizar radar",
                  onPressed: _radarLoading ? null : _refreshRadar,
                  icon: _radarLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                ),
              ],
            ),
      body: FutureBuilder<_RadarTimeline>(
        future: _radarFuture,
        builder: (context, snapshot) {
          final timeline = snapshot.data ?? _loadedTimeline;
          return Stack(
            children: [
              fmap.FlutterMap(
                mapController: _mapController,
                options: fmap.MapOptions(
                  initialCenter: _center,
                  initialZoom: 7,
                  minZoom: 3,
                  maxZoom: 10,
                  interactionOptions: const fmap.InteractionOptions(
                    flags: fmap.InteractiveFlag.all,
                  ),
                ),
                children: [
                  fmap.TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.vortexguard.pro',
                    keepBuffer: 1,
                    panBuffer: 0,
                    maxNativeZoom: 19,
                    maxZoom: 10,
                    tileProvider: _baseMapTileProvider,
                  ),
                  if (_radarVisible &&
                      _selectedLayer == _MapLayer.radar &&
                      timeline != null &&
                      timeline.frames.isNotEmpty)
                    ValueListenableBuilder<int>(
                      valueListenable: _frameIndex,
                      builder: (context, index, child) {
                        final frame =
                            timeline.frames[index % timeline.frames.length];
                        return fmap.TileLayer(
                          urlTemplate: frame.tileUrl,
                          tileDisplay: fmap.TileDisplay.instantaneous(
                            opacity: _radarOpacity,
                          ),
                          minNativeZoom: 2,
                          maxNativeZoom: 7,
                          maxZoom: 10,
                          keepBuffer: 1,
                          panBuffer: 0,
                          tileProvider: _radarTileProvider,
                        );
                      },
                    ),
                  if (_selectedLayer == _MapLayer.satellite)
                    fmap.TileLayer(
                      urlTemplate:
                          'https://gibs.earthdata.nasa.gov/wmts/epsg3857/best/'
                          '${_satelliteProduct.layerName}/default/'
                          '${DateTime.now().toUtc().toIso8601String().substring(0, 10)}'
                          '/GoogleMapsCompatible_Level6/{z}/{y}/{x}.png',
                      tileDisplay: fmap.TileDisplay.instantaneous(
                        opacity: _radarOpacity,
                      ),
                      minNativeZoom: 2,
                      maxNativeZoom: 6,
                      maxZoom: 10,
                      keepBuffer: 1,
                      panBuffer: 0,
                      tileProvider: _radarTileProvider,
                    ),
                  fmap.MarkerLayer(
                    markers: [
                      if (_selectedLayer == _MapLayer.anomalies &&
                          widget.rotationPotential >= 25)
                        fmap.Marker(
                          point: _center,
                          width: 220,
                          height: 220,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _trackingColor.withValues(alpha: 0.10),
                                border: Border.all(
                                  color: _trackingColor.withValues(alpha: 0.75),
                                  width: 2,
                                ),
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Container(
                                  margin: const EdgeInsets.only(top: 12),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xEE141B33),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'ESTIMATIVA AMBIENTAL • NÃO É OBSERVAÇÃO • '
                                    '${widget.rotationPotential.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      color: _trackingColor,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      fmap.Marker(
                        point: _center,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.white,
                          size: 38,
                          shadows: [Shadow(blurRadius: 8)],
                        ),
                      ),
                      if (_selectedLayer == _MapLayer.anomalies &&
                          widget.rotationPotential >= 25)
                        fmap.Marker(
                          point: _center,
                          width: 150,
                          height: 36,
                          child: Tooltip(
                            message:
                                'Sentinela ambiental local: ${widget.tornadoState}',
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xDD141B33),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: _trackingColor),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.track_changes,
                                    color: _trackingColor,
                                    size: 15,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'SENTINELA ${widget.rotationPotential.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      color: _trackingColor,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_citiesVisible)
                        ..._monitoredCities.map(
                          (city) => fmap.Marker(
                            point: ll.LatLng(city.$2, city.$3),
                            width: 110,
                            height: 34,
                            child: Tooltip(
                              message: city.$1,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xDD141B33),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFF22D3EE),
                                  ),
                                ),
                                child: Text(
                                  city.$1,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 9),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  fmap.RichAttributionWidget(
                    attributions: [
                      fmap.TextSourceAttribution('OpenStreetMap'),
                      fmap.TextSourceAttribution('RainViewer'),
                    ],
                  ),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  timeline == null)
                Positioned(
                  top: 112,
                  left: 16,
                  right: 16,
                  child: _mapDataCard(
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Carregando imagens do radar...'),
                        ),
                        IconButton(
                          tooltip: 'Atualizar radar',
                          onPressed: _refreshRadar,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_radarErrorMessage != null)
                Positioned(
                  top: 112,
                  left: 16,
                  right: 16,
                  child: _mapDataCard(
                    child: Row(
                      children: [
                        Icon(Icons.cloud_off, color: Colors.grey.shade400),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            timeline == null
                                ? 'Radar indisponível. O mapa-base continua disponível.'
                                : _radarErrorMessage!,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Atualizar radar',
                          onPressed: _radarLoading ? null : _refreshRadar,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 28,
                child: Column(
                  children: [
                    _mapToggle(
                      icon: _isPlaying ? Icons.pause : Icons.play_arrow,
                      tooltip: _isPlaying
                          ? 'Pausar animação'
                          : 'Reproduzir animação',
                      selected: _isPlaying,
                      onPressed: () => setState(() => _isPlaying = !_isPlaying),
                    ),
                    const SizedBox(height: 6),
                    _mapToggle(
                      icon: Icons.layers,
                      tooltip: 'Mostrar ou ocultar radar',
                      selected: _radarVisible,
                      onPressed: () =>
                          setState(() => _radarVisible = !_radarVisible),
                    ),
                    const SizedBox(height: 6),
                    _mapToggle(
                      icon: Icons.location_city,
                      tooltip: 'Mostrar ou ocultar cidades',
                      selected: _citiesVisible,
                      onPressed: () =>
                          setState(() => _citiesVisible = !_citiesVisible),
                    ),
                    _mapButton(
                      icon: Icons.add,
                      tooltip: 'Aumentar zoom',
                      onPressed: () => _zoomBy(1),
                    ),
                    const SizedBox(height: 6),
                    _mapButton(
                      icon: Icons.remove,
                      tooltip: 'Reduzir zoom',
                      onPressed: () => _zoomBy(-1),
                    ),
                    const SizedBox(height: 6),
                    _mapButton(
                      icon: Icons.my_location,
                      tooltip: 'Voltar para minha localização',
                      onPressed: () => _mapController.move(_center, 7),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xEE141B33),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF22D3EE).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            _selectedLayer.icon,
                            color: const Color(0xFF22D3EE),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<_MapLayer>(
                                value: _selectedLayer,
                                isExpanded: true,
                                isDense: true,
                                dropdownColor: const Color(0xFF141B33),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _selectedLayer = value);
                                  }
                                },
                                items: _MapLayer.values
                                    .map(
                                      (layer) => DropdownMenuItem(
                                        value: layer,
                                        child: Text(layer.label),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _statusChip(
                            label: _radarLoading
                                ? 'ATUALIZANDO'
                                : _radarErrorMessage != null
                                ? 'ÚLTIMO DADO'
                                : _isPlaying
                                ? 'AO VIVO'
                                : 'PAUSADO',
                            color: _radarLoading
                                ? Colors.amber
                                : _radarErrorMessage != null
                                ? Colors.orangeAccent
                                : _isPlaying
                                ? const Color(0xFF42E8A4)
                                : Colors.white70,
                          ),
                          IconButton(
                            tooltip: _immersiveMode
                                ? 'Sair do modo imersivo'
                                : 'Modo imersivo',
                            visualDensity: VisualDensity.compact,
                            onPressed: _toggleImmersiveMode,
                            icon: Icon(
                              _immersiveMode
                                  ? Icons.fullscreen_exit
                                  : Icons.fullscreen,
                            ),
                          ),
                          IconButton(
                            tooltip: _controlsExpanded
                                ? 'Ocultar controles'
                                : 'Mostrar controles',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(
                              () => _controlsExpanded = !_controlsExpanded,
                            ),
                            icon: Icon(
                              _controlsExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                            ),
                          ),
                        ],
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        child: !_controlsExpanded
                            ? const SizedBox.shrink()
                            : Column(
                                children: [
                                  const Divider(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: timeline == null
                                            ? const Text(
                                                'Radar aguardando dados...',
                                                style: TextStyle(fontSize: 11),
                                                overflow: TextOverflow.ellipsis,
                                              )
                                            : ValueListenableBuilder<int>(
                                                valueListenable: _frameIndex,
                                                builder: (context, index, child) {
                                                  final frames =
                                                      timeline.frames;
                                                  final frame =
                                                      frames[index %
                                                          frames.length];
                                                  return Text(
                                                    "${widget.locationName} • "
                                                    "${frame.isNowcast ? 'PREVISÃO' : 'OBSERVADO'} • "
                                                    "${_formatTime(frame.timestamp)} "
                                                    "(${_formatFrameAge(frame)})"
                                                    "${_lastRadarUpdate == null ? '' : ' • atualizado ${_formatTime(_lastRadarUpdate!)}'}",
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  );
                                                },
                                              ),
                                      ),
                                      if (_radarLoading)
                                        const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (timeline != null)
                                    ValueListenableBuilder<int>(
                                      valueListenable: _frameIndex,
                                      builder: (context, index, child) {
                                        final frames = timeline.frames;
                                        final frameIndex =
                                            index % frames.length;
                                        return SliderTheme(
                                          data: SliderTheme.of(context)
                                              .copyWith(
                                                trackHeight: 2,
                                                thumbShape:
                                                    const RoundSliderThumbShape(
                                                      enabledThumbRadius: 6,
                                                    ),
                                                overlayShape:
                                                    SliderComponentShape
                                                        .noOverlay,
                                              ),
                                          child: Slider(
                                            value: frameIndex.toDouble(),
                                            min: 0,
                                            max: (frames.length - 1).toDouble(),
                                            divisions: frames.length > 1
                                                ? frames.length - 1
                                                : null,
                                            label: _formatTime(
                                              frames[frameIndex].timestamp,
                                            ),
                                            onChanged: frames.length > 1
                                                ? (value) => _selectFrame(
                                                    value.round(),
                                                  )
                                                : null,
                                          ),
                                        );
                                      },
                                    ),
                                  if (_radarVisible)
                                    SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 2,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 6,
                                        ),
                                        overlayShape:
                                            SliderComponentShape.noOverlay,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.opacity, size: 15),
                                          Expanded(
                                            child: Slider(
                                              value: _radarOpacity,
                                              min: 0.35,
                                              max: 1,
                                              divisions: 13,
                                              label:
                                                  '${(_radarOpacity * 100).round()}%',
                                              onChanged: (value) => setState(
                                                () => _radarOpacity = value,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${(_radarOpacity * 100).round()}%',
                                            style: const TextStyle(
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (_selectedLayer == _MapLayer.radar)
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        const Text(
                                          'Produto:',
                                          style: TextStyle(fontSize: 10),
                                        ),
                                        DropdownButton<_RadarProduct>(
                                          value: _radarProduct,
                                          isDense: true,
                                          dropdownColor: const Color(
                                            0xFF141B33,
                                          ),
                                          underline: const SizedBox.shrink(),
                                          onChanged: (value) {
                                            if (value == null) return;
                                            setState(
                                              () => _radarProduct = value,
                                            );
                                            _refreshRadar();
                                          },
                                          items: _RadarProduct.values
                                              .map(
                                                (product) => DropdownMenuItem(
                                                  value: product,
                                                  child: Text(
                                                    product.label,
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                        ),
                                        const Text(
                                          'Velocidade:',
                                          style: TextStyle(fontSize: 10),
                                        ),
                                        for (final option
                                            in <(String, Duration)>[
                                              ('lenta', Duration(seconds: 5)),
                                              ('normal', Duration(seconds: 3)),
                                              ('rápida', Duration(seconds: 1)),
                                            ])
                                          ChoiceChip(
                                            label: Text(
                                              option.$1,
                                              style: const TextStyle(
                                                fontSize: 9,
                                              ),
                                            ),
                                            selected:
                                                _animationDuration == option.$2,
                                            onSelected: (selected) {
                                              if (selected) {
                                                _setAnimationDuration(
                                                  option.$2,
                                                );
                                              }
                                            },
                                          ),
                                      ],
                                    ),
                                  if (_selectedLayer == _MapLayer.satellite)
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        const Text(
                                          'Satélite:',
                                          style: TextStyle(fontSize: 10),
                                        ),
                                        for (final product
                                            in _SatelliteProduct.values)
                                          ChoiceChip(
                                            label: Text(
                                              product.label,
                                              style: const TextStyle(
                                                fontSize: 9,
                                              ),
                                            ),
                                            selected:
                                                _satelliteProduct == product,
                                            onSelected: (selected) {
                                              if (selected) {
                                                setState(
                                                  () => _satelliteProduct =
                                                      product,
                                                );
                                              }
                                            },
                                          ),
                                      ],
                                    ),
                                  if (_selectedLayer == _MapLayer.radar)
                                    _buildRadarLegend(),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 88,
                bottom: 28,
                child: FutureBuilder<_MapWeather>(
                  future: _mapWeatherFuture,
                  builder: (context, snapshot) {
                    if (_weatherErrorMessage != null || snapshot.hasError) {
                      return _mapDataCard(
                        child: Row(
                          children: [
                            const Icon(Icons.cloud_off, color: Colors.white70),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _weatherErrorMessage ??
                                    'Dados meteorológicos indisponíveis. '
                                        'Toque para tentar novamente.',
                              ),
                            ),
                            IconButton(
                              tooltip: 'Atualizar dados meteorológicos',
                              onPressed: _weatherLoading
                                  ? null
                                  : _refreshWeather,
                              icon: const Icon(Icons.refresh),
                            ),
                          ],
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return _mapDataCard(
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Atualizando condições em ${widget.locationName}...',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      );
                    }
                    return ValueListenableBuilder<int>(
                      valueListenable: _frameIndex,
                      builder: (context, _, child) =>
                          _buildLayerDataCard(snapshot.data!, timeline),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _mapDataCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xEE141B33),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: child,
    );
  }

  Widget _buildRadarLegend() {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                size: 14,
                color: Colors.grey.shade400,
              ),
              const SizedBox(width: 6),
              Text(
                'INTENSIDADE DA PRECIPITAÇÃO',
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Container(
            height: 7,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF4B3CFF),
                  Color(0xFF1EAEFF),
                  Color(0xFF36D46B),
                  Color(0xFFFFD633),
                  Color(0xFFFF7A00),
                  Color(0xFFE51D3D),
                ],
              ),
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('fraca', style: TextStyle(fontSize: 9)),
              Text('moderada', style: TextStyle(fontSize: 9)),
              Text('forte', style: TextStyle(fontSize: 9)),
              Text('extrema', style: TextStyle(fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLayerDataCard(_MapWeather weather, _RadarTimeline? timeline) {
    final frame = timeline == null || timeline.frames.isEmpty
        ? null
        : timeline.frames[_frameIndex.value % timeline.frames.length];
    final layerTitle = switch (_selectedLayer) {
      _MapLayer.radar => 'Radar composto de precipitação',
      _MapLayer.satellite => 'Satélite GOES',
      _MapLayer.anomalies => 'Anomalias e supercélulas',
      _MapLayer.wind => 'Vento local',
      _MapLayer.temperature => 'Temperatura local',
      _MapLayer.pressure => 'Pressão local',
      _MapLayer.rain => 'Chuva local',
    };
    final layerIcon = _selectedLayer.icon;
    return _mapDataCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(layerIcon, color: const Color(0xFF22D3EE), size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$layerTitle • ${widget.locationName}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _formatTime(weather.updatedAt),
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _layerMetrics(weather, timeline, frame),
          ),
          const SizedBox(height: 10),
          _buildCellTrackingCard(),
        ],
      ),
    );
  }

  Widget _buildCellTrackingCard() {
    final hasSignal = widget.rotationPotential >= 25;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: _trackingColor.withValues(alpha: hasSignal ? 0.10 : 0.05),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _trackingColor.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            hasSignal ? Icons.track_changes : Icons.info_outline,
            color: _trackingColor,
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              hasSignal
                  ? 'SENTINELA DE CÉLULA • ${widget.tornadoState} • '
                        'trajetória não calculada'
                  : 'RASTREAMENTO DE CÉLULA INATIVO • sem sinal ambiental suficiente',
              style: TextStyle(
                color: _trackingColor,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            '${widget.severeStormRisk.toStringAsFixed(0)}%',
            style: TextStyle(
              color: _trackingColor,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _layerMetrics(
    _MapWeather weather,
    _RadarTimeline? timeline,
    _RadarFrame? frame,
  ) {
    return switch (_selectedLayer) {
      _MapLayer.radar => [
        _weatherMetric(
          'Frame',
          frame == null
              ? 'indisponível'
              : '${frame.isNowcast ? 'previsão' : 'observado'} '
                    '${_formatTime(frame.timestamp)}',
        ),
        _weatherMetric(
          'Janela',
          timeline == null
              ? 'indisponível'
              : '${timeline.frames.length} frames',
        ),
        _weatherMetric(
          'Chuva local',
          '${weather.precipitation.toStringAsFixed(1)} mm',
        ),
        _weatherMetric(
          'Próx. hora',
          '${weather.nextHourProbability.toStringAsFixed(0)}% chance',
        ),
      ],
      _MapLayer.satellite => [
        _weatherMetric('Produto', 'Band 13 / térmico'),
        _weatherMetric('Nuvens', '${weather.cloudCover.toStringAsFixed(0)}%'),
        _weatherMetric('Visibilidade', _formatVisibility(weather.visibility)),
        _weatherMetric('Limite', 'Imagem orbital; não confirma rotação'),
      ],
      _MapLayer.anomalies => [
        _weatherMetric(
          'Potencial',
          '${widget.rotationPotential.toStringAsFixed(0)}%',
        ),
        _weatherMetric(
          'Risco severo',
          '${widget.severeStormRisk.toStringAsFixed(0)}%',
        ),
        _weatherMetric(
          'Rajada',
          '${weather.gustSpeed.toStringAsFixed(1)} km/h',
        ),
        _weatherMetric(
          'Limite',
          'Indicador ambiental; não é confirmação Doppler',
        ),
      ],
      _MapLayer.wind => [
        _weatherMetric('Vento', '${weather.windSpeed.toStringAsFixed(1)} km/h'),
        _weatherMetric(
          'Rajada',
          '${weather.gustSpeed.toStringAsFixed(1)} km/h',
        ),
        _weatherMetric(
          'Direção',
          '${_windDirectionLabel(weather.windDirection)} '
              '${weather.windDirection.toStringAsFixed(0)}°',
        ),
        _weatherMetric('Escala', _windScale(weather.windSpeed)),
      ],
      _MapLayer.temperature => [
        _weatherMetric('Agora', '${weather.temperature.toStringAsFixed(1)} °C'),
        _weatherMetric(
          'Sensação',
          '${weather.apparentTemperature.toStringAsFixed(1)} °C',
        ),
        _weatherMetric('Umidade', '${weather.humidity.toStringAsFixed(0)}%'),
        _weatherMetric('Orvalho', '${weather.dewPoint.toStringAsFixed(1)} °C'),
        _weatherMetric(
          'Próx. hora',
          '${weather.nextHourTemperature.toStringAsFixed(1)} °C',
        ),
      ],
      _MapLayer.pressure => [
        _weatherMetric('Pressão', '${weather.pressure.toStringAsFixed(1)} hPa'),
        _weatherMetric('Tendência', _pressureTrend(weather.pressureChange)),
        _weatherMetric(
          'Nebulosidade',
          '${weather.cloudCover.toStringAsFixed(0)}%',
        ),
        _weatherMetric('Visibilidade', _formatVisibility(weather.visibility)),
      ],
      _MapLayer.rain => [
        _weatherMetric(
          'Agora',
          '${weather.precipitation.toStringAsFixed(1)} mm',
        ),
        _weatherMetric(
          'Próx. hora',
          '${weather.nextHourPrecipitation.toStringAsFixed(1)} mm',
        ),
        _weatherMetric(
          'Probabilidade',
          '${weather.nextHourProbability.toStringAsFixed(0)}%',
        ),
        _weatherMetric('Tipo', _precipitationType(weather)),
        _weatherMetric('Visibilidade', _formatVisibility(weather.visibility)),
        _weatherMetric('Condição', _weatherDescription(weather.weatherCode)),
      ],
    };
  }

  Widget _weatherMetric(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label\n',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 10),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatVisibility(double meters) {
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '${meters.round()} m';
  }

  String _windDirectionLabel(double degrees) {
    const directions = ['N', 'NE', 'L', 'SE', 'S', 'SO', 'O', 'NO'];
    final index = ((degrees % 360) / 45).round() % directions.length;
    return directions[index];
  }

  String _windScale(double speed) {
    if (speed < 1) return 'calmo';
    if (speed < 6) return 'brisa leve';
    if (speed < 20) return 'brisa moderada';
    if (speed < 39) return 'vento forte';
    if (speed < 62) return 'muito forte';
    return 'tempestade';
  }

  String _pressureTrend(double? change) {
    if (change == null || change.abs() < 0.1) return 'estável';
    final direction = change > 0 ? 'subindo' : 'caindo';
    return '$direction ${change.abs().toStringAsFixed(1)} hPa';
  }

  String _precipitationType(_MapWeather weather) {
    if (weather.snowfall > 0) return 'neve';
    if (weather.showers > 0) return 'pancadas';
    if (weather.rain > 0) return 'chuva';
    if (weather.precipitation > 0) return 'precipitação';
    return 'sem chuva';
  }

  String _weatherDescription(int code) {
    return switch (code) {
      0 => 'céu limpo',
      1 || 2 => 'parcialmente nublado',
      3 => 'nublado',
      45 || 48 => 'neblina',
      51 || 53 || 55 => 'garoa',
      56 || 57 => 'garoa congelante',
      61 || 63 || 65 => 'chuva',
      66 || 67 => 'chuva congelante',
      71 || 73 || 75 || 77 => 'neve',
      80 || 81 || 82 => 'pancadas de chuva',
      85 || 86 => 'pancadas de neve',
      95 => 'trovoada',
      96 || 99 => 'trovoada com granizo',
      _ => 'condição desconhecida',
    };
  }
}

class _RadarFrame {
  const _RadarFrame({
    required this.tileUrl,
    required this.timestamp,
    required this.isNowcast,
  });

  final String tileUrl;
  final DateTime timestamp;
  final bool isNowcast;
}

enum _RadarProduct {
  standard('Padrão', '1_1'),
  universal('Universal', '0_1'),
  contrast('Alto contraste', '4_1'),
  smooth('Suavizado', '1_0');

  const _RadarProduct(this.label, this.tileSuffix);

  final String label;
  final String tileSuffix;
}

enum _SatelliteProduct {
  infrared('Infravermelho', 'GOES-East_ABI_Band13_DayNightCombo'),
  trueColor('Cor natural', 'GOES-East_ABI_GeoColor'),
  waterVapor('Vapor d’água', 'GOES-East_ABI_Band09'),
  thermal('Térmico', 'GOES-East_ABI_Band13');

  const _SatelliteProduct(this.label, this.layerName);

  final String label;
  final String layerName;
}

enum _MapLayer {
  radar('Radar composto de precipitação', Icons.radar),
  satellite('Satélite', Icons.satellite_alt),
  anomalies('Anomalias / supercélula', Icons.track_changes),
  wind('Vento local', Icons.air),
  temperature('Temperatura local', Icons.thermostat),
  pressure('Pressão local', Icons.speed),
  rain('Chuva local', Icons.water_drop);

  const _MapLayer(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _MapWeather {
  const _MapWeather({
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.dewPoint,
    required this.pressure,
    required this.windSpeed,
    required this.gustSpeed,
    required this.windDirection,
    required this.precipitation,
    required this.rain,
    required this.showers,
    required this.snowfall,
    required this.weatherCode,
    required this.cloudCover,
    required this.visibility,
    required this.nextHourTemperature,
    required this.nextHourProbability,
    required this.nextHourPrecipitation,
    required this.pressureChange,
    required this.updatedAt,
  });

  final double temperature;
  final double apparentTemperature;
  final double humidity;
  final double dewPoint;
  final double pressure;
  final double windSpeed;
  final double gustSpeed;
  final double windDirection;
  final double precipitation;
  final double rain;
  final double showers;
  final double snowfall;
  final int weatherCode;
  final double cloudCover;
  final double visibility;
  final double nextHourTemperature;
  final double nextHourProbability;
  final double nextHourPrecipitation;
  final double? pressureChange;
  final DateTime updatedAt;
}

class _RadarTimeline {
  const _RadarTimeline({required this.frames});

  final List<_RadarFrame> frames;
}

class WeatherHistoryScreen extends StatefulWidget {
  const WeatherHistoryScreen({super.key});

  @override
  State<WeatherHistoryScreen> createState() => _WeatherHistoryScreenState();
}

class _WeatherHistoryScreenState extends State<WeatherHistoryScreen> {
  final WeatherPersistence _persistence = WeatherPersistence();
  late DateTime _from;
  late DateTime _to;
  List<WeatherHistoryEntry> _entries = [];
  List<WeatherAggregate> _aggregates = [];
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _to = now;
    _from = now.subtract(const Duration(days: 30));
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    final entries = await _persistence.loadHistory(from: _from, to: _to);
    if (!mounted) return;
    setState(() {
      _entries = entries.reversed.toList(growable: false);
      _aggregates = WeatherAggregation.aggregate(entries, from: _from, to: _to);
      _loading = false;
    });
  }

  Future<void> _setRange(Duration duration) async {
    final now = DateTime.now();
    setState(() {
      _to = now;
      _from = now.subtract(duration);
    });
    await _loadHistory();
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: isFrom ? _from : _to,
      helpText: isFrom ? 'Início do período' : 'Fim do período',
    );
    if (selected == null || !mounted) return;
    final date = isFrom
        ? DateTime(selected.year, selected.month, selected.day)
        : DateTime(selected.year, selected.month, selected.day, 23, 59, 59);
    setState(() {
      if (isFrom) {
        _from = date;
      } else {
        _to = date;
      }
    });
    await _loadHistory();
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final csv = await _persistence.exportHistoryCsv(from: _from, to: _to);
      final location = await getSaveLocation(
        suggestedName: 'vortexguard_historico.csv',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'CSV', extensions: ['csv']),
        ],
      );
      if (location == null || !mounted) return;
      await XFile.fromData(
        Uint8List.fromList(utf8.encode(csv)),
        name: 'vortexguard_historico.csv',
        mimeType: 'text/csv',
      ).saveTo(location.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSV exportado para ${location.path}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao exportar histórico: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTimestamp(DateTime date) {
    return '${_formatDate(date)} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HISTÓRICO METEOROLÓGICO'),
        actions: [
          IconButton(
            tooltip: 'Exportar CSV',
            onPressed: _exporting || _entries.isEmpty ? null : _exportCsv,
            icon: _exporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFilters(),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_entries.isEmpty)
              _buildEmptyState()
            else ...[
              _buildSummary(),
              const SizedBox(height: 12),
              _buildCharts(),
              const SizedBox(height: 12),
              ..._entries.map(_buildEntry),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Período de consulta',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: true),
                    icon: const Icon(Icons.event),
                    label: Text('De ${_formatDate(_from)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: false),
                    icon: const Icon(Icons.event),
                    label: Text('Até ${_formatDate(_to)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _rangeButton('24 HORAS', const Duration(hours: 24)),
                _rangeButton('7 DIAS', const Duration(days: 7)),
                _rangeButton('30 DIAS', const Duration(days: 30)),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _exporting || _entries.isEmpty ? null : _exportCsv,
              icon: const Icon(Icons.file_download),
              label: const Text('EXPORTAR PERÍODO EM CSV'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rangeButton(String label, Duration duration) {
    return OutlinedButton(
      onPressed: () => _setRange(duration),
      child: Text(label),
    );
  }

  Widget _buildCharts() {
    if (_aggregates.length < 2) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Gráficos aguardando pelo menos duas leituras reais no período.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }
    return Column(
      children: [
        _buildChartCard(
          title: 'Temperatura média',
          unit: '°C',
          first: _aggregates.map((item) => item.temperature).toList(),
          second: const [],
          firstColor: Colors.orangeAccent,
          secondColor: Colors.transparent,
        ),
        _buildChartCard(
          title: 'Pressão média',
          unit: 'hPa',
          first: _aggregates.map((item) => item.pressure).toList(),
          second: const [],
          firstColor: Colors.lightBlueAccent,
          secondColor: Colors.transparent,
        ),
        _buildChartCard(
          title: 'Rajada máxima',
          unit: 'km/h',
          first: _aggregates.map((item) => item.gustSpeed).toList(),
          second: const [],
          firstColor: Colors.amber,
          secondColor: Colors.transparent,
        ),
        _buildChartCard(
          title: 'Risco severo máximo',
          unit: '%',
          first: _aggregates.map((item) => item.severeStormRisk).toList(),
          second: const [],
          firstColor: Colors.redAccent,
          secondColor: Colors.transparent,
        ),
      ],
    );
  }

  Widget _buildChartCard({
    required String title,
    required String unit,
    required List<double> first,
    required List<double> second,
    required Color firstColor,
    required Color secondColor,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(unit, style: TextStyle(color: Colors.grey.shade500)),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _HistoryChartPainter(
                  first: first,
                  second: second,
                  firstColor: firstColor,
                  secondColor: secondColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final maxRisk = _entries.map((entry) => entry.severeStormRisk).reduce(max);
    final maxWind = _entries.map((entry) => entry.gustSpeed).reduce(max);
    return Text(
      '${_entries.length} leituras • maior risco ${maxRisk.toStringAsFixed(0)}% '
      '• maior rajada ${maxWind.toStringAsFixed(1)} km/h',
      style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
    );
  }

  Widget _buildEntry(WeatherHistoryEntry entry) {
    final riskColor = entry.severeStormRisk >= 75
        ? Colors.redAccent
        : entry.severeStormRisk >= 50
        ? Colors.orange
        : entry.severeStormRisk >= 25
        ? Colors.amber
        : Colors.greenAccent;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: riskColor.withValues(alpha: 0.18),
          child: Icon(Icons.cloud, color: riskColor),
        ),
        title: Text(
          '${entry.temperature.toStringAsFixed(1)} °C • '
          '${entry.pressure.toStringAsFixed(1)} hPa',
        ),
        subtitle: Text(
          '${_formatTimestamp(entry.timestamp)} • ${entry.location}\n'
          'Vento ${entry.windSpeed.toStringAsFixed(1)} km/h '
          '• Rajada ${entry.gustSpeed.toStringAsFixed(1)} km/h '
          '• Risco ${entry.severeStormRisk.toStringAsFixed(0)}%',
        ),
        isThreeLine: true,
        trailing: Icon(Icons.circle, size: 12, color: riskColor),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(Icons.history_toggle_off, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text('Nenhuma leitura no período selecionado'),
          SizedBox(height: 6),
          Text(
            'As leituras reais serão adicionadas automaticamente após cada atualização.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _HistoryChartPainter extends CustomPainter {
  _HistoryChartPainter({
    required this.first,
    required this.second,
    required this.firstColor,
    required this.secondColor,
  });

  final List<double> first;
  final List<double> second;
  final Color firstColor;
  final Color secondColor;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...first, ...second].where((value) => value.isFinite).toList();
    if (all.isEmpty) return;
    final minimum = all.reduce(min).toDouble();
    final maximum = all.reduce(max).toDouble();
    final range = max(maximum - minimum, 1).toDouble();
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      final y = size.height * index / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    _drawLine(canvas, size, first, minimum, range, firstColor);
    _drawLine(canvas, size, second, minimum, range, secondColor);
  }

  void _drawLine(
    Canvas canvas,
    Size size,
    List<double> values,
    double minimum,
    double range,
    Color color,
  ) {
    if (values.length < 2) return;
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = size.width * index / (values.length - 1);
      final y = size.height - ((values[index] - minimum) / range * size.height);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_HistoryChartPainter oldDelegate) =>
      oldDelegate.first != first || oldDelegate.second != second;
}

class _VortexWallpaperPainter extends CustomPainter {
  _VortexWallpaperPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.82, size.height * 0.36);
    final radius = size.longestSide * 0.62;
    final rotation = phase * 2 * pi;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF4F8CFF).withValues(alpha: 0.075);
    for (var index = 0; index < 7; index++) {
      final ringRadius = radius * (0.28 + index * 0.105);
      canvas.drawCircle(center, ringRadius, ringPaint);
    }

    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF22D3EE).withValues(alpha: 0.055);
    for (var index = 0; index < 16; index++) {
      final angle = rotation + index * pi / 8;
      final start = center + Offset(cos(angle), sin(angle)) * radius * 0.18;
      final end = center + Offset(cos(angle), sin(angle)) * radius * 1.1;
      canvas.drawLine(start, end, rayPaint);
    }

    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (var index = 0; index < 18; index++) {
      final angle = rotation * (index.isEven ? 1 : -0.7) + index * 2.4;
      final orbit = radius * (0.32 + (index % 5) * 0.11);
      final position = center + Offset(cos(angle), sin(angle)) * orbit;
      particlePaint.color =
          (index.isEven ? const Color(0xFF22D3EE) : const Color(0xFF4F8CFF))
              .withValues(alpha: 0.16);
      canvas.drawCircle(position, index % 3 == 0 ? 2.2 : 1.2, particlePaint);
    }
  }

  @override
  bool shouldRepaint(_VortexWallpaperPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class _OfficialAlert {
  const _OfficialAlert({
    required this.description,
    required this.severity,
    required this.municipalities,
    required this.validUntil,
  });

  final String description;
  final String severity;
  final String municipalities;
  final String validUntil;

  static _OfficialAlert? fromJson(Map<String, dynamic> json) {
    final description = json['descricao'] as String?;
    final severity = json['severidade'] as String?;
    if (description == null || severity == null) return null;
    final municipalities = (json['municipios'] as String? ?? '')
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('à', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');
    final endDate = json['fim'] as String? ?? '';
    final endTime = json['hora_fim'] as String? ?? '';
    return _OfficialAlert(
      description: description,
      severity: severity,
      municipalities: municipalities,
      validUntil: endDate.isEmpty
          ? 'validade não informada'
          : 'até $endDate $endTime',
    );
  }
}

class _LocationSuggestion {
  const _LocationSuggestion({
    required this.query,
    required this.name,
    required this.subtitle,
  });

  final String query;
  final String name;
  final String subtitle;

  static _LocationSuggestion? fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    if (name is! String || name.trim().isEmpty) return null;
    if (latitude is! num || longitude is! num) return null;
    final region = json['admin1'] as String?;
    final country = json['country'] as String?;
    final subtitle = [
      if (region != null && region.isNotEmpty) region,
      if (country != null && country.isNotEmpty) country,
    ].join(' • ');
    return _LocationSuggestion(
      query: [
        name,
        if (region != null && region.isNotEmpty) region,
        if (country != null && country.isNotEmpty) country,
      ].join(', '),
      name: name,
      subtitle: subtitle.isEmpty
          ? '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}'
          : subtitle,
    );
  }
}

class _PressureSample {
  final DateTime time;
  final double value;
  _PressureSample(this.time, this.value);
}

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final double maxValue;

  _SparklinePainter(this.data, this.color, this.maxValue);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final normalized = (data[i] / maxValue).clamp(0.0, 1.0);
      final y = size.height - normalized * size.height;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) => true;
}
