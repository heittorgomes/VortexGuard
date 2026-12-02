/// Decide como o app se conecta ao broker MQTT do VortexGuard.
///
/// Há dois modos:
/// * **Demonstração pública** (padrão, sem credenciais): `broker.hivemq.com`
///   na porta 1883, sem TLS, ou um broker local em `127.0.0.1`/`localhost`.
///   É o modo usado nas apresentações da disciplina; os dados são de
///   simulação e qualquer pessoa pode ler o tópico.
/// * **Seguro** (com usuário e senha): broker privado com TLS na porta 8883,
///   verificação do certificado e do nome do servidor. As credenciais vêm do
///   ambiente em tempo de execução e nunca são embutidas no aplicativo.
///
/// Configuração parcial (só usuário ou só senha, host público com
/// credenciais, porta diferente de 8883 no modo seguro, host remoto sem TLS)
/// é recusada: [resolve] devolve `null` e o app não se conecta.
enum MqttMode { publicDemo, secure }

class MqttEndpoint {
  const MqttEndpoint._({
    required this.host,
    required this.port,
    required this.mode,
    this.username,
    this.password,
  });

  static const publicDemoHost = 'broker.hivemq.com';
  static const publicDemoPort = 1883;
  static const securePort = 8883;
  static const _loopbackHosts = {'127.0.0.1', 'localhost', '::1'};

  final String host;
  final int port;
  final MqttMode mode;
  final String? username;
  final String? password;

  bool get isSecure => mode == MqttMode.secure;

  /// [port] igual a 0 significa "porta padrão do modo".
  static MqttEndpoint? resolve({
    String host = '',
    int port = 0,
    String? username,
    String? password,
  }) {
    final h = host.trim();
    final hasUser = username != null && username.isNotEmpty;
    final hasPassword = password != null && password.isNotEmpty;

    if (hasUser != hasPassword) return null;

    if (hasUser && hasPassword) {
      final p = port == 0 ? securePort : port;
      if (h.isEmpty || h.toLowerCase() == publicDemoHost || p != securePort) {
        return null;
      }
      return MqttEndpoint._(
        host: h,
        port: p,
        mode: MqttMode.secure,
        username: username,
        password: password,
      );
    }

    final demoHost = h.isEmpty ? publicDemoHost : h;
    final lower = demoHost.toLowerCase();
    if (lower != publicDemoHost && !_loopbackHosts.contains(lower)) {
      return null;
    }
    final p = port == 0 ? publicDemoPort : port;
    if (p <= 0 || p > 65535) return null;
    return MqttEndpoint._(host: demoHost, port: p, mode: MqttMode.publicDemo);
  }
}
