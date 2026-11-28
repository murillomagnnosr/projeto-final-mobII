import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/auth/auth_session.dart';
import 'package:diario_treinos/data/auth/session_storage.dart';
import 'package:diario_treinos/data/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('login guarda a sessão e ela é restaurada ao reabrir', () async {
    final storage = InMemorySessionStorage();
    final session = AuthSession(FakeAuthRepository(), storage);
    await session.restore();
    expect(session.isSignedIn, isFalse);

    await session.login('murillo@treino.dev', '123456');
    expect(session.user, murillo);

    final reopened = AuthSession(FakeAuthRepository(), storage);
    await reopened.restore();
    expect(reopened.token, 'token-murillo');
  });

  test('login com erro não abre sessão', () async {
    final session = await newSession(signedIn: false);
    await expectLater(
      session.login('murillo@treino.dev', 'x'),
      throwsA(isA<ApiException>()),
    );
    expect(session.isSignedIn, isFalse);
  });

  test('logout avisa o servidor e limpa, mesmo se o servidor falhar', () async {
    final auth = FakeAuthRepository()
      ..failWith = const ApiException('Sem conexão com o servidor.');
    final storage = InMemorySessionStorage(
      const SessionData(token: 't', user: murillo),
    );
    final session = AuthSession(auth, storage);
    await session.restore();

    var notified = 0;
    session.addListener(() => notified++);
    await session.logout();

    expect(auth.logoutCalls, 1);
    expect(session.isSignedIn, isFalse);
    expect(await storage.read(), isNull);
    expect(notified, greaterThan(0));
  });

  test('expire só age se houver sessão', () async {
    final session = await newSession(signedIn: false);
    session.expire();
    expect(session.takeSignOutReason(), isNull);
  });

  test('iniciais e primeiro nome do usuário', () {
    expect(murillo.initials, 'M');
    expect(murillo.firstName, 'Murillo');
    const full = User(id: 'y', name: 'Maria Silva', email: 'm@s.dev');
    expect(full.initials, 'MS');
    const solo = User(id: 'x', name: 'madonna', email: 'm@x.dev');
    expect(solo.initials, 'M');
  });
}
