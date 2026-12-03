// Contrato do servidor mock (docs/api.md), testado via HTTP de verdade
// numa porta livre e sem latência.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../tool/mock_server/cli.dart';
import '../../tool/mock_server/mock_server.dart';
import '../../tool/mock_server/seed.dart';

void main() {
  late MockServer server;

  /// Token enviado por [call]; o setUp entra como murillo (conta com o seed).
  String? token;

  Uri url(String path) => Uri.parse('${server.baseUrl}$path');

  Future<(int, dynamic)> call(
    String method,
    String path, [
    Object? body,
  ]) async {
    final request = http.Request(method, url(path));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(await request.send());
    final text = utf8.decode(response.bodyBytes);
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  }

  String errorCode(dynamic body) => (body as Map)['error']['code'] as String;

  Future<String> login(String identifier) async {
    final saved = token;
    token = null;
    final (status, body) = await call('POST', '/auth/login', {
      'login': identifier,
      'password': '123456',
    });
    token = saved;
    expect(status, 200, reason: 'login de $identifier');
    return body['token'] as String;
  }

  setUp(() async {
    server = await startMockServer(
      port: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => DateTime(2026, 11, 27),
    );
    token = null;
    token = await login('murillo');
  });

  tearDown(() => server.close());

  group('autenticação', () {
    test('login pelo usuário devolve token e usuário (sem senha)', () async {
      token = null;
      final (status, body) = await call('POST', '/auth/login', {
        'login': ' MURILLO ',
        'password': '123456',
      });
      expect(status, 200);
      expect(body['token'], isA<String>());
      expect(body['user'], {
        'id': 'u-1',
        'username': 'murillo',
        'name': 'Murillo',
        'email': 'murillo@treino.dev',
      });
    });

    test('login também aceita o e-mail (e a chave antiga "email")', () async {
      token = null;
      for (final body in [
        {'login': 'admin@treino.dev', 'password': '123456'},
        {'email': 'admin', 'password': '123456'},
      ]) {
        final (status, response) = await call('POST', '/auth/login', body);
        expect(status, 200, reason: '$body');
        expect(response['user']['username'], 'admin');
      }
    });

    test('credenciais erradas: 401; campos vazios: 400', () async {
      token = null;
      final (wrong, body) = await call('POST', '/auth/login', {
        'login': 'murillo',
        'password': 'x',
      });
      expect(wrong, 401);
      expect(errorCode(body), 'invalid_credentials');
      expect(body['error']['message'], 'Usuário ou senha incorretos.');
      final (unknown, _) = await call('POST', '/auth/login', {
        'login': 'ana',
        'password': '123456',
      });
      expect(unknown, 401);
      final (empty, _) = await call('POST', '/auth/login', {'login': ''});
      expect(empty, 400);
    });

    test('rotas de dados exigem token válido', () async {
      token = null;
      final (none, body) = await call('GET', '/exercises');
      expect(none, 401);
      expect(errorCode(body), 'unauthorized');
      token = 'inventado';
      expect((await call('GET', '/logs')).$1, 401);
    });

    test('GET /auth/me devolve o usuário do token', () async {
      final (status, body) = await call('GET', '/auth/me');
      expect(status, 200);
      expect(body['username'], 'murillo');
    });

    test('logout invalida o token', () async {
      expect((await call('POST', '/auth/logout')).$1, 204);
      expect((await call('GET', '/exercises')).$1, 401);
    });

    test('cada usuário só vê os próprios dados', () async {
      token = await login('admin');
      final (_, empty) = await call('GET', '/exercises');
      expect(empty, isEmpty);
      await call('PUT', '/exercises/b1', {
        'name': 'Supino reto', // mesmo nome do murillo: não conflita
        'muscleGroup': 'peito',
      });
      expect((await call('GET', '/exercises')).$2, hasLength(1));

      token = await login('murillo');
      expect(
        (await call('GET', '/exercises')).$2,
        hasLength(seedExerciseCount),
      );
      expect((await call('DELETE', '/exercises/b1')).$1, 404);
    });
  });

  test('começa com o seed: exercícios em ordem alfabética', () async {
    final (status, body) = await call('GET', '/exercises');
    expect(status, 200);
    final names = (body as List).map((e) => e['name']).toList();
    expect(names, hasLength(seedExerciseCount));
    expect(names.first, 'Abdominal bicicleta');
    expect(server.logCount, seedExerciseCount * seedWeeks);
  });

  test('GET /logs filtra por exercício e ordena por data', () async {
    final (status, body) = await call('GET', '/logs?exerciseId=ex-1');
    expect(status, 200);
    final logs = body as List;
    expect(logs, hasLength(seedWeeks));
    final dates = logs.map((l) => l['date'] as String).toList();
    expect(dates, [...dates]..sort());
    expect(
      logs.last['date'],
      startsWith('2026-11-23'),
      reason: 'Supino é de segunda',
    );
  });

  test('seed segue a divisão semanal: grupos e quantidade por dia', () async {
    final (_, body) = await call('GET', '/exercises');
    final perDay = <int, int>{};
    final groupsPerDay = <int, Set<String>>{};
    for (final e in body as List) {
      final day = e['weekday'] as int;
      perDay.update(day, (n) => n + 1, ifAbsent: () => 1);
      groupsPerDay.putIfAbsent(day, () => {}).add(e['muscleGroup'] as String);
    }
    expect(perDay, {1: 7, 2: 8, 3: 9, 4: 6, 5: 8});
    expect(groupsPerDay, {
      1: {'peito', 'triceps'},
      2: {'costas', 'biceps'},
      3: {'pernas'},
      4: {'ombros'},
      5: {'costas', 'abdomen'},
    });

    // Na ordem de cadastro, segunda segue a ordem do treino do usuário.
    final monday = (body).where((e) => e['weekday'] == 1).toList()
      ..sort(
        (a, b) =>
            (a['createdAt'] as String).compareTo(b['createdAt'] as String),
      );
    expect(monday.map((e) => e['name']), [
      'Supino reto com barra',
      'Supino inclinado com halteres',
      'Crucifixo na máquina (peck deck)',
      'Crossover na polia',
      'Tríceps testa',
      'Tríceps corda',
      'Tríceps francês com halter',
    ]);

    // Cada treino do seed cai no dia da semana do seu exercício.
    final (_, logs) = await call('GET', '/logs');
    final dayOf = {
      for (final e in body) e['id'] as String: e['weekday'] as int,
    };
    for (final log in logs as List) {
      final date = DateTime.parse(log['date'] as String);
      expect(date.weekday, dayOf[log['exerciseId']]);
    }
  });

  test(
    'PUT /exercises aceita dia de 1 a 5 ou null; outros valores 400',
    () async {
      for (final weekday in [1, 5, null]) {
        final (status, saved) = await call('PUT', '/exercises/d', {
          'name': 'Prancha',
          'muscleGroup': 'abdomen',
          'weekday': weekday,
        });
        expect(status, anyOf(200, 201), reason: 'weekday $weekday');
        expect(saved['weekday'], weekday);
      }
      for (final weekday in [0, 6, 7, 'seg']) {
        final (status, body) = await call('PUT', '/exercises/d', {
          'name': 'Prancha',
          'muscleGroup': 'abdomen',
          'weekday': weekday,
        });
        expect(status, 400, reason: 'weekday $weekday');
        expect(errorCode(body), 'validation');
      }
    },
  );

  test('PUT /exercises/{id} cria (201) e depois atualiza (200)', () async {
    final body = {'name': ' Hack machine ', 'muscleGroup': 'pernas'};
    final (created, saved) = await call('PUT', '/exercises/novo', body);
    expect(created, 201);
    expect(saved['name'], 'Hack machine');
    expect(saved['id'], 'novo');

    final (updated, _) = await call('PUT', '/exercises/novo', {
      'name': 'Hack machine 45°',
      'muscleGroup': 'pernas',
    });
    expect(updated, 200);
    final (_, one) = await call('GET', '/exercises/novo');
    expect(one['name'], 'Hack machine 45°');
  });

  test('valida exercício: nome duplicado 409, campos inválidos 400', () async {
    final (dup, dupBody) = await call('PUT', '/exercises/x', {
      'name': 'SUPINO RETO COM BARRA',
      'muscleGroup': 'peito',
    });
    expect(dup, 409);
    expect(errorCode(dupBody), 'duplicate_name');
    expect(
      dupBody['error']['message'],
      'Já existe um exercício com esse nome.',
    );

    final (empty, _) = await call('PUT', '/exercises/x', {
      'name': '  ',
      'muscleGroup': 'peito',
    });
    expect(empty, 400);
    final (group, _) = await call('PUT', '/exercises/x', {
      'name': 'Prancha',
      'muscleGroup': 'core',
    });
    expect(group, 400);

    final request = http.Request('PUT', url('/exercises/x'))
      ..headers['Authorization'] = 'Bearer $token'
      ..body = 'oops';
    final response = await http.Response.fromStream(await request.send());
    expect(response.statusCode, 400);
  });

  test('PUT /logs/{id} valida séries e exercício', () async {
    final valid = {
      'exerciseId': 'ex-1',
      'date': '2026-11-27T00:00:00.000',
      'sets': [
        {'reps': 10, 'weightKg': 65},
      ],
      'notes': '  ok ',
    };
    final (created, saved) = await call('PUT', '/logs/novo', valid);
    expect(created, 201);
    expect(saved['sets'][0]['weightKg'], 65.0);
    expect(saved['notes'], 'ok');

    final (unknown, body) = await call('PUT', '/logs/n2', {
      ...valid,
      'exerciseId': 'nao-existe',
    });
    expect(unknown, 422);
    expect(errorCode(body), 'unknown_exercise');

    for (final sets in [
      <Object>[],
      [
        {'reps': 0, 'weightKg': 10},
      ],
      [
        {'reps': 5, 'weightKg': -1},
      ],
    ]) {
      final (status, _) = await call('PUT', '/logs/n3', {
        ...valid,
        'sets': sets,
      });
      expect(status, 400, reason: 'sets: $sets');
    }
  });

  test('DELETE /exercises/{id} apaga também os treinos (cascata)', () async {
    final (status, body) = await call('DELETE', '/exercises/ex-1');
    expect(status, 204);
    expect(body, isNull);
    final (_, logs) = await call('GET', '/logs?exerciseId=ex-1');
    expect(logs, isEmpty);
    final (again, _) = await call('DELETE', '/exercises/ex-1');
    expect(again, 404);
  });

  test('DELETE /logs/{id}: 204 e depois 404', () async {
    expect((await call('DELETE', '/logs/log-1-1')).$1, 204);
    expect((await call('DELETE', '/logs/log-1-1')).$1, 404);
  });

  test('rotas desconhecidas e métodos não suportados', () async {
    expect((await call('GET', '/nada')).$1, 404);
    final (status, body) = await call('PATCH', '/logs');
    expect(status, 405);
    expect(errorCode(body), 'method_not_allowed');
  });

  test('CORS: preflight OPTIONS liberado para o app web', () async {
    final request = http.Request('OPTIONS', url('/exercises'));
    final response = await request.send();
    expect(response.statusCode, 204);
    expect(response.headers['access-control-allow-origin'], '*');
    expect(response.headers['access-control-allow-methods'], contains('PUT'));
    expect(
      response.headers['access-control-allow-headers'],
      contains('Authorization'),
    );
  });

  test('POST /dev/reset volta ao seed ou esvazia', () async {
    await call('DELETE', '/exercises/ex-1');
    final (_, empty) = await call('POST', '/dev/reset?empty=true');
    expect(empty, {'exercises': 0, 'logs': 0});
    final (_, seeded) = await call('POST', '/dev/reset');
    expect(seeded, {
      'exercises': seedExerciseCount,
      'logs': seedExerciseCount * seedWeeks,
    });
  });

  group('opções de linha de comando', () {
    test('padrões: porta 8090 e latência 150–400 ms', () {
      final options = parseMockServerOptions([], {});
      expect(options.port, 8090);
      expect(options.minLatency, const Duration(milliseconds: 150));
      expect(options.maxLatency, const Duration(milliseconds: 400));
      expect(options.seed, isTrue);
    });

    test('--port tem prioridade sobre PORT; --empty desliga o seed', () {
      final options = parseMockServerOptions(
        ['--port', '9000', '--empty'],
        {'PORT': '7000', 'LATENCY_MIN_MS': '0', 'LATENCY_MAX_MS': '0'},
      );
      expect(options.port, 9000);
      expect(options.seed, isFalse);
      expect(options.maxLatency, Duration.zero);
      expect(parseMockServerOptions([], {'PORT': '7000'}).port, 7000);
    });

    test('valores inválidos viram FormatException', () {
      expect(
        () => parseMockServerOptions(['--port', 'x'], {}),
        throwsFormatException,
      );
      expect(
        () => parseMockServerOptions(['--porta'], {}),
        throwsFormatException,
      );
      expect(
        () => parseMockServerOptions([], {
          'LATENCY_MIN_MS': '500',
          'LATENCY_MAX_MS': '100',
        }),
        throwsFormatException,
      );
    });
  });
}
