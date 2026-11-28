import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/auth/auth_repository.dart';
import 'package:diario_treinos/data/models/user.dart';

const ana = User(id: 'u-1', name: 'Ana Souza', email: 'ana@treino.dev');

/// Autenticação falsa: aceita ana@treino.dev / 123456, como o mock.
class FakeAuthRepository implements AuthRepository {
  int logoutCalls = 0;

  /// Quando definido, login/logout lançam este erro.
  Object? failWith;

  @override
  Future<SessionData> login(String email, String password) async {
    if (failWith != null) throw failWith!;
    if (email.toLowerCase() != ana.email || password != '123456') {
      throw const ApiException('E-mail ou senha incorretos.', statusCode: 401);
    }
    return const SessionData(token: 'token-ana', user: ana);
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    if (failWith != null) throw failWith!;
  }
}
