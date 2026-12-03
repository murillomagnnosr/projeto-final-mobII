// Servidor mock da API do Diário de Treinos, como biblioteca: usado pelo
// `tool/mock_server.dart` (linha de comando) e pelos testes.
//
// Usa só dart:io, sem dependências. Os dados ficam em memória, separados por
// usuário, e começam com o seed de `seed.dart`. Rotas de dados exigem o
// token do login (`Authorization: Bearer <token>`). Contrato em docs/api.md.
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
/// [seed] `false` começa sem exercícios/treinos (as contas continuam).
/// [clock] define "hoje" para o seed. [log] recebe uma linha por requisição.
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

/// Exercícios e treinos de um usuário.
class _UserData {
  final Map<String, Map<String, dynamic>> exercises = {};
  final Map<String, Map<String, dynamic>> logs = {};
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
  final Random _random = Random.secure();

  final Map<String, _UserData> _data = {};

  /// Token → id do usuário. Reiniciar o servidor invalida todos.
  final Map<String, String> _tokens = {};

  int get port => _server.port;
  String get baseUrl => 'http://localhost:$port';
  int get exerciseCount =>
      _data.values.fold(0, (sum, d) => sum + d.exercises.length);
  int get logCount => _data.values.fold(0, (sum, d) => sum + d.logs.length);

  /// Volta ao seed inicial (ou esvazia, com [seed] `false`). Os tokens
  /// emitidos continuam válidos.
  void reset({bool seed = true}) {
    _data.clear();
    final sample = buildSeed(_clock());
    for (final user in seedUsers) {
      final data = _data[user['id'] as String] = _UserData();
      if (!seed || user['withSampleData'] != true) continue;
      for (final e in sample.exercises) {
        data.exercises[e['id'] as String] = Map.of(e);
      }
      for (final l in sample.logs) {
        data.logs[l['id'] as String] = Map.of(l);
      }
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
      ..set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

    if (request.method == 'OPTIONS') {
      response.statusCode = HttpStatus.noContent;
      await response.close();
      return;
    }

    await _simulateLatency();

    final path = request.uri.pathSegments.where((s) => s.isNotEmpty).toList();
    switch ((request.method, path)) {
      // --- públicas ----------------------------------------------------------
      case ('GET', ['health']):
        return _send(response, 200, {'status': 'ok'});
      case ('POST', ['auth', 'login']):
        return _send(response, 200, _login(await _readBody(request)));
      case ('POST', ['dev', 'reset']):
        reset(seed: request.uri.queryParameters['empty'] != 'true');
        return _send(response, 200, {
          'exercises': exerciseCount,
          'logs': logCount,
        });

      // --- sessão ------------------------------------------------------------
      case ('GET', ['auth', 'me']):
        return _send(response, 200, _publicUser(_authenticate(request)));
      case ('POST', ['auth', 'logout']):
        _authenticate(request);
        _tokens.remove(_bearer(request));
        return _sendEmpty(response);

      // --- dados do usuário logado ------------------------------------------
      case ('GET', ['exercises']):
        return _send(response, 200, _sortedExercises(_userData(request)));
      case ('GET', ['exercises', final id]):
        return _send(response, 200, _findExercise(_userData(request), id));
      case ('PUT', ['exercises', final id]):
        final data = _userData(request);
        final body = await _readBody(request);
        final created = !data.exercises.containsKey(id);
        data.exercises[id] = _validateExercise(data, id, body);
        return _send(response, created ? 201 : 200, data.exercises[id]);
      case ('DELETE', ['exercises', final id]):
        final data = _userData(request);
        _findExercise(data, id);
        data.exercises.remove(id);
        data.logs.removeWhere((_, log) => log['exerciseId'] == id);
        return _sendEmpty(response);

      case ('GET', ['logs']):
        final exerciseId = request.uri.queryParameters['exerciseId'];
        return _send(
          response,
          200,
          _sortedLogs(_userData(request), exerciseId),
        );
      case ('PUT', ['logs', final id]):
        final data = _userData(request);
        final body = await _readBody(request);
        final created = !data.logs.containsKey(id);
        data.logs[id] = _validateLog(data, id, body);
        return _send(response, created ? 201 : 200, data.logs[id]);
      case ('DELETE', ['logs', final id]):
        if (_userData(request).logs.remove(id) == null) {
          throw const _ApiError(404, 'not_found', 'Treino não encontrado.');
        }
        return _sendEmpty(response);

      case (
        _,
        ['exercises', ...] ||
            ['logs', ...] ||
            ['health'] ||
            ['auth', ...] ||
            ['dev', ...],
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
  // Autenticação

  Map<String, Object> _login(Map<String, dynamic> body) {
    // `login` aceita o usuário ou o e-mail; `email` continua aceito.
    final login = body['login'] ?? body['email'];
    final password = body['password'];
    if (login is! String ||
        login.trim().isEmpty ||
        password is! String ||
        password.isEmpty) {
      throw const _ApiError(400, 'validation', 'Informe usuário e senha.');
    }
    final identifier = login.trim().toLowerCase();
    final matches = seedUsers.where(
      (u) =>
          (u['username'] == identifier ||
              (u['email'] as String).toLowerCase() == identifier) &&
          u['password'] == password,
    );
    if (matches.isEmpty) {
      throw const _ApiError(
        401,
        'invalid_credentials',
        'Usuário ou senha incorretos.',
      );
    }
    final token = _newToken();
    _tokens[token] = matches.first['id'] as String;
    return {'token': token, 'user': _publicUser(matches.first)};
  }

  /// Usuário dono do token da requisição; 401 se não houver token válido.
  Map<String, Object> _authenticate(HttpRequest request) {
    final userId = _tokens[_bearer(request)];
    if (userId == null) {
      throw const _ApiError(
        401,
        'unauthorized',
        'Sessão inválida ou expirada. Entre novamente.',
      );
    }
    return seedUsers.firstWhere((u) => u['id'] == userId);
  }

  _UserData _userData(HttpRequest request) =>
      _data[_authenticate(request)['id']]!;

  static String? _bearer(HttpRequest request) {
    final header = request.headers.value(HttpHeaders.authorizationHeader);
    if (header == null || !header.startsWith('Bearer ')) return null;
    return header.substring('Bearer '.length).trim();
  }

  static Map<String, Object> _publicUser(Map<String, Object> user) => {
    'id': user['id']!,
    'username': user['username']!,
    'name': user['name']!,
    'email': user['email']!,
  };

  String _newToken() => List.generate(
    32,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  // ---------------------------------------------------------------------------
  // Consultas

  static List<Map<String, dynamic>> _sortedExercises(_UserData data) =>
      data.exercises.values.toList()..sort(
        (a, b) => (a['name'] as String).toLowerCase().compareTo(
          (b['name'] as String).toLowerCase(),
        ),
      );

  static List<Map<String, dynamic>> _sortedLogs(
    _UserData data,
    String? exerciseId,
  ) =>
      data.logs.values
          .where((l) => exerciseId == null || l['exerciseId'] == exerciseId)
          .toList()
        ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

  static Map<String, dynamic> _findExercise(_UserData data, String id) =>
      data.exercises[id] ??
      (throw const _ApiError(404, 'not_found', 'Exercício não encontrado.'));

  // ---------------------------------------------------------------------------
  // Validação

  Map<String, dynamic> _validateExercise(
    _UserData data,
    String id,
    Map<String, dynamic> body,
  ) {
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
    final duplicate = data.exercises.values.any(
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
    final weekday = body['weekday'];
    if (weekday != null &&
        (weekday is! int || !trainingWeekdays.contains(weekday))) {
      throw const _ApiError(
        400,
        'validation',
        'Dia da semana inválido. Use 1 (segunda) a 5 (sexta) ou null.',
      );
    }
    final createdAt =
        _parseDate(body['createdAt']) ??
        _parseDate(data.exercises[id]?['createdAt']) ??
        _clock();
    return {
      'id': id,
      'name': name,
      'muscleGroup': group,
      'weekday': weekday,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> _validateLog(
    _UserData data,
    String id,
    Map<String, dynamic> body,
  ) {
    final exerciseId = body['exerciseId'];
    if (exerciseId is! String || !data.exercises.containsKey(exerciseId)) {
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
