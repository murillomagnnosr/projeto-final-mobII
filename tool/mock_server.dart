// Servidor mock da API do Diário de Treinos (contrato em docs/api.md).
//
// Uso: dart run tool/mock_server.dart [--port <porta>] [--empty]
// Contas (usuário ou e-mail / senha): murillo / 123456 (com dados) e
// admin / 123456 (vazia).
// Sobe em http://localhost:8090 (no emulador Android, http://10.0.2.2:8090)
// já com 5 exercícios e 10 semanas de treinos de exemplo.
//
// A implementação fica em tool/mock_server/mock_server.dart, que os testes
// importam para subir o mock numa porta livre e sem latência.
import 'dart:io';

import 'mock_server/cli.dart';
import 'mock_server/mock_server.dart';

Future<void> main(List<String> args) async {
  final MockServerOptions options;
  try {
    options = parseMockServerOptions(args, Platform.environment);
  } on FormatException catch (e) {
    stderr
      ..writeln('Erro: ${e.message}')
      ..writeln()
      ..writeln(mockServerUsage);
    exitCode = exitUsage;
    return;
  }
  if (options.help) {
    stdout.writeln(mockServerUsage);
    return;
  }

  final MockServer server;
  try {
    server = await startMockServer(
      port: options.port,
      minLatency: options.minLatency,
      maxLatency: options.maxLatency,
      seed: options.seed,
      log: stdout.writeln,
    );
  } on SocketException catch (e) {
    stderr.writeln(
      'Não foi possível escutar na porta ${options.port} '
      '(${e.osError?.message ?? e.message}). '
      'Outro mock já está rodando? Use --port ou PORT para escolher outra.',
    );
    exitCode = exitPortBusy;
    return;
  }

  stdout
    ..writeln('Mock do Diário de Treinos em http://localhost:${server.port}')
    ..writeln('Emulador Android: http://10.0.2.2:${server.port}')
    ..writeln(
      'Contas: murillo / 123456 (${server.exerciseCount} exercícios, '
      '${server.logCount} treinos) e admin / 123456 (vazia).',
    )
    ..writeln(
      'Latência: ${options.minLatency.inMilliseconds}–'
      '${options.maxLatency.inMilliseconds} ms. Ctrl+C para parar.',
    );
}
