import '../api/api_client.dart';
import '../models/user.dart';

/// Contrato de autenticação.
abstract interface class AuthRepository {
  /// Entra com e-mail e senha. Lança [ApiException] (ex.: 401 credenciais
  /// incorretas, ou erro de rede).
  Future<SessionData> login(String email, String password);

  /// Invalida o token atual no servidor.
  Future<void> logout();
}

/// Autenticação pela API do servidor mock (`POST /auth/login`, `/auth/logout`).
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<SessionData> login(String email, String password) async {
    final json = await _api.post('/auth/login', {
      'email': email.trim(),
      'password': password,
    });
    return SessionData.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<void> logout() => _api.post('/auth/logout');
}
