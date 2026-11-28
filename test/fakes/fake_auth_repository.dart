import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/auth/auth_repository.dart';
import 'package:diario_treinos/data/models/user.dart';

const murillo = User(id: 'u-1', name: 'Murillo', email: 'murillo@treino.dev');

/// Autenticação falsa: aceita `murillo` (ou o e-mail) / 123456, como o mock.
class FakeAuthRepository implements AuthRepository {
  int logoutCalls = 0;

  /// Quando definido, login/logout lançam este erro.
  Object? failWith;

  @override
  Future<SessionData> login(String identifier, String password) async {
    if (failWith != null) throw failWith!;
    final id = identifier.trim().toLowerCase();
    final known = id == 'murillo' || id == murillo.email;
    if (!known || password != '123456') {
      throw const ApiException('Usuário ou senha incorretos.', statusCode: 401);
    }
    return const SessionData(token: 'token-murillo', user: murillo);
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    if (failWith != null) throw failWith!;
  }
}
