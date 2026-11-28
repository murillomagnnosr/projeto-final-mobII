import 'package:flutter/foundation.dart';

import '../models/user.dart';
import 'auth_repository.dart';
import 'session_storage.dart';

/// Estado global de autenticação: quem está logado e com qual token.
///
/// O `AuthGate` observa esta classe para decidir entre a tela de login e o
/// app; o `ApiClient` lê o [token] para enviar em cada requisição e chama
/// [expire] quando o servidor responde 401.
class AuthSession extends ChangeNotifier {
  AuthSession(this._repository, this._storage);

  static const expiredMessage = 'Sua sessão expirou. Entre novamente.';

  final AuthRepository _repository;
  final SessionStorage _storage;

  SessionData? _session;
  String? _signOutReason;

  bool get isSignedIn => _session != null;
  String? get token => _session?.token;
  User? get user => _session?.user;

  /// Recupera a sessão salva (chamado uma vez ao abrir o app).
  Future<void> restore() async {
    _session = await _storage.read();
    notifyListeners();
  }

  /// Faz login e guarda a sessão. Lança o erro do repositório se falhar.
  Future<void> login(String identifier, String password) async {
    final session = await _repository.login(identifier, password);
    await _storage.write(session);
    _session = session;
    _signOutReason = null;
    notifyListeners();
  }

  /// Sai: avisa o servidor (sem bloquear se ele estiver fora) e limpa tudo.
  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // o token some do aparelho de qualquer forma
    }
    await _clear();
  }

  /// O servidor recusou o token (401): volta para o login com um aviso.
  void expire() {
    if (!isSignedIn) return;
    _signOutReason = expiredMessage;
    _clear();
  }

  /// Motivo da última saída forçada; lido uma vez pela tela de login.
  String? takeSignOutReason() {
    final reason = _signOutReason;
    _signOutReason = null;
    return reason;
  }

  Future<void> _clear() async {
    _session = null;
    notifyListeners();
    await _storage.clear();
  }
}
