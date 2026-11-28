// Servidor mock da API do Diário de Treinos, como biblioteca: usado pelo
// `tool/mock_server.dart` (linha de comando) e pelos testes.
//
// Usa só dart:io, sem dependências. Os dados ficam em memória e começam com
// o seed de `seed.dart`. O contrato está documentado em docs/api.md.
//
// Exemplo em teste:
//
//   final server = await startMockServer(
//     port: 0,
//     minLatency: Duration.zero,
//     maxLatency: Duration.zero,
//   );
//   // ... requisições em server.baseUrl ...
//   await server.close();
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'seed.dart';

/// Grupos musculares aceitos pela API.
const muscleGroups = {
  'peito',
  'costas',
  'pernas',
  'ombros',
  'biceps',
  'triceps',
  'abdomen',
  'outro',
};

/// Sobe o mock e devolve o servidor já escutando.
///
/// [port] 0 escolhe uma porta livre (veja [MockServer.port]). O endereço
/// padrão aceita conexões de qualquer interface IPv4 (emulador, navegador,
/// aparelho na rede). A latência de cada requisição é sorteada entre
/// [minLatency] e [maxLatency]; `Duration.zero` nos dois a desliga.
/// [seed] `false` começa sem dados. [clock] define "hoje" para o seed.
/// [log] recebe uma linha por requisição.
Future<MockServer> startMockServer({
  int port = MockServer.defaultPort,
  Object? address,
  Duration minLatency = MockServer.defaultMinLatency,
  Duration maxLatency = MockServer.defaultMaxLatency,
  bool seed = true,
  DateTime Function()? clock,
  void Function(String line)? log,
}) async {
  if (minLatency.isNegative || maxLatency < minLatency) {
    throw ArgumentError(
      'Latência inválida: mínimo $minLatency, máximo $maxLatency',
    );
  }
  final server = await HttpServer.bind(
    address ?? InternetAddress.anyIPv4,
    port,
  );
  return MockServer._(
    server,
    minLatency: minLatency,
    maxLatency: maxLatency,
    clock: clock ?? DateTime.now,
    log: log,
  )..reset(seed: seed);
}

/// Um mock em execução, com os próprios dados em memória.
class MockServer {
  MockServer._(
    this._server, {
    required this.minLatency,
    required this.maxLatency,
    required this._clock,
    this._log,
  }) {
    _server.listen((request) => unawaited(_handleSafely(request)));
  }

  static const defaultPort = 8090;
  static const defaultMinLatency = Duration(milliseconds: 150);
  static const defaultMaxLatency = Duration(milliseconds: 400);
  static const maxNameLength = 40;
  static const maxSets = 20;
  static const maxNotesLength = 200;

  final HttpServer _server;
  final Duration minLatency;
  final Duration maxLatency;
  final DateTime Function() _clock;
  final void Function(String line)? _log;
  final Random _random = Random();

  final Map<String, Map<String, dynamic>> _exercises = {};
  final Map<String, Map<String, dynamic>> _logs = {};

  int get port => _server.port;
  String get baseUrl => 'http://localhost:$port';
  int get exerciseCount => _exercises.length;
  int get logCount => _logs.length;

  /// Volta ao seed inicial (ou esvazia, com [seed] `false`).
  void reset({bool seed = true}) {
    _exercises.clear();
    _logs.clear();
    if (!seed) return;
    final data = buildSeed(_clock());
    for (final e in data.exercises) {
      _exercises[e['id'] as String] = e;
    }
    for (final l in data.logs) {
      _logs[l['id'] as String] = l;
    }
  }

  Future<void> close() => _server.close(force: true);

  // ---------------------------------------------------------------------------
  // Roteamento

  Future<void> _handleSafely(HttpRequest request) async {
    final watch = Stopwatch()..start();
    final response = request.response;
    try {
      await _handle(request);
    } on _ApiError catch (e) {
      await _sendError(response, e);
    } catch (e) {
      await _sendError(
        response,
        _ApiError(500, 'internal', 'Erro interno: $e'),
      );
    }
    _log?.call(
      '${request.method} ${request.uri} -> ${response.statusCode} '
      '(${watch.elapsedMilliseconds} ms)',
    );
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, PUT, POST, DELETE, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type');

    if (request.method == 'OPTIONS') {
      response.statusCode = HttpStatus.noContent;
      await response.close();
      return;
    }

    await _simulateLatency();

    final path = request.uri.pathSegments.where((s) => s.isNotEmpty).toList();
    switch ((request.method, path)) {
      case ('GET', ['health']):
        return _send(response, 200, {'status': 'ok'});

      case ('GET', ['exercises']):
        return _send(response, 200, _sortedExercises());
      case ('GET', ['exercises', final id]):
        return _send(response, 200, _findExercise(id));
      case ('PUT', ['exercises', final id]):
        final body = await _readBody(request);
        final created = !_exercises.containsKey(id);
        _exercises[id] = _validateExercise(id, body);
        return _send(response, created ? 201 : 200, _exercises[id]);
      case ('DELETE', ['exercises', final id]):
        _findExercise(id);
        _exercises.remove(id);
        _logs.removeWhere((_, log) => log['exerciseId'] == id);
        return _sendEmpty(response);

      case ('GET', ['logs']):
        final exerciseId = request.uri.queryParameters['exerciseId'];
        return _send(response, 200, _sortedLogs(exerciseId));
      case ('PUT', ['logs', final id]):
        final body = await _readBody(request);
        final created = !_logs.containsKey(id);
        _logs[id] = _validateLog(id, body);
        return _send(response, created ? 201 : 200, _logs[id]);
      case ('DELETE', ['logs', final id]):
        if (_logs.remove(id) == null) {
          throw const _ApiError(404, 'not_found', 'Treino não encontrado.');
        }
        return _sendEmpty(response);

      case ('POST', ['dev', 'reset']):
        reset(seed: request.uri.queryParameters['empty'] != 'true');
        return _send(response, 200, {
          'exercises': exerciseCount,
          'logs': logCount,
        });

      case (
        _,
        ['exercises', ...] || ['logs', ...] || ['health'] || ['dev', ...],
      ):
        throw _ApiError(
          405,
          'method_not_allowed',
          'Método ${request.method} não suportado em ${request.uri.path}.',
        );
      default:
        throw _ApiError(
          404,
          'not_found',
          'Rota não encontrada: ${request.uri.path}',
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Consultas

  List<Map<String, dynamic>> _sortedExercises() => _exercises.values.toList()
    ..sort(
      (a, b) => (a['name'] as String).toLowerCase().compareTo(
        (b['name'] as String).toLowerCase(),
      ),
    );

  List<Map<String, dynamic>> _sortedLogs(String? exerciseId) =>
      _logs.values
          .where((l) => exerciseId == null || l['exerciseId'] == exerciseId)
          .toList()
        ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

  Map<String, dynamic> _findExercise(String id) =>
      _exercises[id] ??
      (throw const _ApiError(404, 'not_found', 'Exercício não encontrado.'));

  // ---------------------------------------------------------------------------
  // Validação

  Map<String, dynamic> _validateExercise(String id, Map<String, dynamic> body) {
    final rawName = body['name'];
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const _ApiError(400, 'validation', 'Informe o nome do exercício.');
    }
    final name = rawName.trim();
    if (name.length > maxNameLength) {
      throw const _ApiError(
        400,
        'validation',
        'Use no máximo $maxNameLength caracteres.',
      );
    }
    final duplicate = _exercises.values.any(
      (e) =>
          e['id'] != id &&
          (e['name'] as String).toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      throw const _ApiError(
        409,
        'duplicate_name',
        'Já existe um exercício com esse nome.',
      );
    }
    final group = body['muscleGroup'];
    if (group is! String || !muscleGroups.contains(group)) {
      throw _ApiError(
        400,
        'validation',
        'Grupo muscular inválido. Use: ${muscleGroups.join(', ')}.',
      );
    }
    final createdAt =
        _parseDate(body['createdAt']) ??
        _parseDate(_exercises[id]?['createdAt']) ??
        _clock();
    return {
      'id': id,
      'name': name,
      'muscleGroup': group,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> _validateLog(String id, Map<String, dynamic> body) {
    final exerciseId = body['exerciseId'];
    if (exerciseId is! String || !_exercises.containsKey(exerciseId)) {
      throw const _ApiError(
        422,
        'unknown_exercise',
        'Exercício não encontrado.',
      );
    }
    final date = _parseDate(body['date']);
    if (date == null) {
      throw const _ApiError(400, 'validation', 'Data inválida.');
    }
    final rawSets = body['sets'];
    if (rawSets is! List || rawSets.isEmpty || rawSets.length > maxSets) {
      throw const _ApiError(
        400,
        'validation',
        'Informe de 1 a $maxSets séries.',
      );
    }
    final sets = <Map<String, dynamic>>[];
    for (final raw in rawSets) {
      final reps = raw is Map ? raw['reps'] : null;
      final weight = raw is Map ? raw['weightKg'] : null;
      if (reps is! int || reps < 1 || reps > 999) {
        throw const _ApiError(
          400,
          'validation',
          'Repetições devem estar entre 1 e 999.',
        );
      }
      if (weight is! num || weight < 0 || weight > 1000) {
        throw const _ApiError(
          400,
          'validation',
          'Carga deve estar entre 0 e 1000 kg.',
        );
      }
      sets.add({'reps': reps, 'weightKg': weight.toDouble()});
    }
    final notes = body['notes'] ?? '';
    if (notes is! String || notes.length > maxNotesLength) {
      throw const _ApiError(
        400,
        'validation',
        'Observações com no máximo $maxNotesLength caracteres.',
      );
    }
    return {
      'id': id,
      'exerciseId': exerciseId,
      'date': date.toIso8601String(),
      'sets': sets,
      'notes': notes.trim(),
    };
  }

  static DateTime? _parseDate(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  // ---------------------------------------------------------------------------
  // HTTP

  Future<void> _simulateLatency() async {
    if (maxLatency == Duration.zero) return;
    final spread = maxLatency.inMilliseconds - minLatency.inMilliseconds;
    final ms = minLatency.inMilliseconds + _random.nextInt(spread + 1);
    await Future<void>.delayed(Duration(milliseconds: ms));
  }

  static Future<Map<String, dynamic>> _readBody(HttpRequest request) async {
    final text = await utf8.decoder.bind(request).join();
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // cai no erro abaixo
    }
    throw const _ApiError(
      400,
      'invalid_json',
      'O corpo da requisição deve ser um objeto JSON.',
    );
  }

  static Future<void> _send(
    HttpResponse response,
    int status,
    Object? body,
  ) async {
    response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await response.close();
  }

  static Future<void> _sendEmpty(HttpResponse response) async {
    response.statusCode = HttpStatus.noContent;
    await response.close();
  }

  static Future<void> _sendError(HttpResponse response, _ApiError error) =>
      _send(response, error.status, {
        'error': {'code': error.code, 'message': error.message},
      });
}

/// Erro de negócio que vira a resposta `{"error": {"code", "message"}}`.
class _ApiError implements Exception {
  const _ApiError(this.status, this.code, this.message);

  final int status;
  final String code;
  final String message;
}
