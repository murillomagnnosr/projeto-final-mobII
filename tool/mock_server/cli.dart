// Leitura das opções de linha de comando e das variáveis de ambiente do
// `tool/mock_server.dart`, separada do `main` para poder ser testada.
import 'mock_server.dart';

/// Ajuda mostrada por `--help` e junto de um erro de uso.
const mockServerUsage =
    '''
Uso: dart run tool/mock_server.dart [--port <porta>] [--empty]

Opções:
  -p, --port <porta>  porta HTTP (padrão: \$PORT ou ${MockServer.defaultPort}; 0 escolhe uma livre)
      --empty         começa sem dados (sem o seed de exemplo)
  -h, --help          mostra esta ajuda

Variáveis de ambiente:
  PORT            porta, quando --port não é informado
  LATENCY_MIN_MS  latência mínima por requisição, em ms (padrão 150)
  LATENCY_MAX_MS  latência máxima por requisição, em ms (padrão 400)''';

/// Código de saída para uso inválido (`EX_USAGE`).
const exitUsage = 64;

/// Código de saída quando a porta não pode ser aberta.
const exitPortBusy = 1;

class MockServerOptions {
  const MockServerOptions({
    required this.port,
    required this.minLatency,
    required this.maxLatency,
    this.seed = true,
    this.help = false,
  });

  final int port;
  final Duration minLatency;
  final Duration maxLatency;
  final bool seed;
  final bool help;
}

/// Lê [args] e [env]. Lança [FormatException] com a mensagem para o usuário
/// quando algo é inválido.
MockServerOptions parseMockServerOptions(
  List<String> args,
  Map<String, String> env,
) {
  final help = args.contains('-h') || args.contains('--help');
  final port =
      _parsePort(args) ?? _envInt(env, 'PORT') ?? MockServer.defaultPort;
  if (port < 0 || port > 65535) {
    throw FormatException('porta fora da faixa 0–65535: $port');
  }
  final minMs =
      _envInt(env, 'LATENCY_MIN_MS') ??
      MockServer.defaultMinLatency.inMilliseconds;
  final maxMs =
      _envInt(env, 'LATENCY_MAX_MS') ??
      MockServer.defaultMaxLatency.inMilliseconds;
  if (minMs < 0 || maxMs < minMs) {
    throw FormatException('latência inválida: mínimo $minMs, máximo $maxMs');
  }
  final known = {'-h', '--help', '--empty', '-p', '--port'};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '-p' || arg == '--port') {
      i++; // pula o valor
      continue;
    }
    if (!known.contains(arg) && !arg.startsWith('--port=')) {
      throw FormatException('opção desconhecida: $arg');
    }
  }
  return MockServerOptions(
    port: port,
    minLatency: Duration(milliseconds: minMs),
    maxLatency: Duration(milliseconds: maxMs),
    seed: !args.contains('--empty'),
    help: help,
  );
}

int? _parsePort(List<String> args) {
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    String? value;
    if (arg.startsWith('--port=')) {
      value = arg.substring('--port='.length);
    } else if (arg == '-p' || arg == '--port') {
      if (i + 1 >= args.length) {
        throw FormatException('$arg precisa de um valor');
      }
      value = args[i + 1];
    }
    if (value != null) {
      return int.tryParse(value) ??
          (throw FormatException('porta inválida: $value'));
    }
  }
  return null;
}

int? _envInt(Map<String, String> env, String name) {
  final raw = env[name];
  if (raw == null || raw.trim().isEmpty) return null;
  return int.tryParse(raw.trim()) ??
      (throw FormatException('$name deve ser um número inteiro: $raw'));
}
