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

  setUp(() async {
    server = await startMockServer(
      port: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => DateTime(2026, 11, 27),
    );
  });

  tearDown(() => server.close());

  Uri url(String path) => Uri.parse('${server.baseUrl}$path');

  Future<(int, dynamic)> call(
    String method,
    String path, [
    Object? body,
  ]) async {
    final request = http.Request(method, url(path));
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(await request.send());
    final text = utf8.decode(response.bodyBytes);
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  }

  String errorCode(dynamic body) => (body as Map)['error']['code'] as String;

  test('começa com o seed: 5 exercícios em ordem alfabética', () async {
    final (status, body) = await call('GET', '/exercises');
    expect(status, 200);
    final names = (body as List).map((e) => e['name']).toList();
    expect(names, hasLength(5));
    expect(names.first, 'Agachamento livre');
    expect(server.logCount, 5 * seedWeeks);
  });

  test('GET /logs filtra por exercício e ordena por data', () async {
    final (status, body) = await call('GET', '/logs?exerciseId=ex-1');
    expect(status, 200);
    final logs = body as List;
    expect(logs, hasLength(seedWeeks));
    final dates = logs.map((l) => l['date'] as String).toList();
    expect(dates, [...dates]..sort());
    expect(logs.last['date'], startsWith('2026-11-27'));
  });

  test('PUT /exercises/{id} cria (201) e depois atualiza (200)', () async {
    final body = {'name': ' Leg press ', 'muscleGroup': 'pernas'};
    final (created, saved) = await call('PUT', '/exercises/novo', body);
    expect(created, 201);
    expect(saved['name'], 'Leg press');
    expect(saved['id'], 'novo');

    final (updated, _) = await call('PUT', '/exercises/novo', {
      'name': 'Leg press 45°',
      'muscleGroup': 'pernas',
    });
    expect(updated, 200);
    final (_, one) = await call('GET', '/exercises/novo');
    expect(one['name'], 'Leg press 45°');
  });

  test('valida exercício: nome duplicado 409, campos inválidos 400', () async {
    final (dup, dupBody) = await call('PUT', '/exercises/x', {
      'name': 'SUPINO RETO',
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

    final request = http.Request('PUT', url('/exercises/x'))..body = 'oops';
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
  });

  test('POST /dev/reset volta ao seed ou esvazia', () async {
    await call('DELETE', '/exercises/ex-1');
    final (_, empty) = await call('POST', '/dev/reset?empty=true');
    expect(empty, {'exercises': 0, 'logs': 0});
    final (_, seeded) = await call('POST', '/dev/reset');
    expect(seeded, {'exercises': 5, 'logs': 5 * seedWeeks});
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
