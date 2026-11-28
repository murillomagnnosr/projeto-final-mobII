// Ponta a ponta: o repositório HTTP do app falando com o servidor mock real.
import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/auth/auth_repository.dart';
import 'package:diario_treinos/data/auth/auth_session.dart';
import 'package:diario_treinos/data/auth/session_storage.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/data/models/user.dart';
import 'package:diario_treinos/data/repositories/remote_workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/mock_server/mock_server.dart';
import '../../tool/mock_server/seed.dart';
import '../helpers.dart';

void main() {
  late MockServer server;
  late ApiClient api;
  late AuthSession session;
  late RemoteWorkoutRepository repository;

  // Mesma montagem do main.dart: o ApiClient lê o token da sessão.
  setUp(() async {
    server = await startMockServer(
      port: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
    );
    api = ApiClient(
      baseUrl: server.baseUrl,
      tokenProvider: () => session.token,
      onUnauthorized: () => session.expire(),
    );
    session = AuthSession(RemoteAuthRepository(api), InMemorySessionStorage());
    repository = RemoteWorkoutRepository(api);
    await session.login('ana@treino.dev', '123456');
  });

  tearDown(() async {
    api.close();
    await server.close();
  });

  group('autenticação', () {
    test('login pela API traz o usuário e libera os dados', () async {
      expect(session.user?.name, 'Ana Souza');
      expect(session.token, isNotEmpty);
    });

    test('senha errada: ApiException 401 sem derrubar a sessão', () async {
      await session.logout();
      await expectLater(
        session.login('ana@treino.dev', 'errada'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'E-mail ou senha incorretos.',
              ),
        ),
      );
      expect(session.takeSignOutReason(), isNull);
    });

    test('token recusado (401) expira a sessão com aviso', () async {
      final oldToken = session.token!;
      await session.logout(); // servidor invalida o token
      // Simula o app ainda usando o token antigo:
      final stale = AuthSession(
        RemoteAuthRepository(api),
        InMemorySessionStorage(SessionData(token: oldToken, user: ana)),
      );
      await stale.restore();
      session = stale;

      await expectLater(
        repository.getExercises(),
        throwsA(isA<ApiException>()),
      );
      expect(stale.isSignedIn, isFalse);
      expect(stale.takeSignOutReason(), AuthSession.expiredMessage);
    });

    test('Bruno entra e não vê os dados da Ana', () async {
      await session.logout();
      await session.login('bruno@treino.dev', '123456');
      expect(await repository.getExercises(), isEmpty);
    });
  });

  test('lê exercícios e treinos do seed do servidor', () async {
    final exercises = await repository.getExercises();
    expect(exercises, hasLength(5));
    final supino = exercises.firstWhere((e) => e.name == 'Supino reto');
    expect(supino.muscleGroup, MuscleGroup.peito);

    final logs = await repository.getLogs(exerciseId: supino.id);
    expect(logs, hasLength(seedWeeks));
    expect(logs.first.date.isBefore(logs.last.date), isTrue);
    expect(logs.last.maxWeight, 62.5);
    expect(await repository.getLogs(), hasLength(5 * seedWeeks));
  });

  test('cria, edita e exclui exercício e treino pela API', () async {
    await repository.saveExercise(
      exercise('meu-id', 'Leg press', MuscleGroup.pernas),
    );
    await repository.saveLog(
      log('treino-1', 'meu-id', DateTime(2026, 11, 20), [(12, 150), (10, 160)]),
    );
    await repository.saveLog(
      log('treino-1', 'meu-id', DateTime(2026, 11, 20), [(12, 170)]),
    );

    final logs = await repository.getLogs(exerciseId: 'meu-id');
    expect(logs.single.maxWeight, 170);

    await repository.deleteLog('treino-1');
    expect(await repository.getLogs(exerciseId: 'meu-id'), isEmpty);

    await repository.deleteExercise('meu-id');
    final names = (await repository.getExercises()).map((e) => e.name);
    expect(names, isNot(contains('Leg press')));
  });

  test('erro de validação do servidor chega como ApiException', () async {
    await expectLater(
      repository.saveExercise(exercise('x', 'supino RETO')),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having(
              (e) => e.message,
              'message',
              'Já existe um exercício com esse nome.',
            ),
      ),
    );
  });

  test('servidor fora do ar vira ApiException de rede', () async {
    final port = server.port;
    await server.close();
    final offline = RemoteWorkoutRepository(
      ApiClient(baseUrl: 'http://localhost:$port'),
    );
    await expectLater(
      offline.getExercises(),
      throwsA(
        isA<ApiException>().having((e) => e.isNetworkError, 'rede', isTrue),
      ),
    );
  });
}
