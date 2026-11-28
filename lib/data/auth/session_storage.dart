import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

/// Onde a sessão fica guardada entre aberturas do app.
abstract interface class SessionStorage {
  Future<SessionData?> read();
  Future<void> write(SessionData session);
  Future<void> clear();
}

/// Guarda a sessão no aparelho com `shared_preferences`.
class SharedPreferencesSessionStorage implements SessionStorage {
  SharedPreferencesSessionStorage(this._prefs);

  static const key = 'diario_treinos.session.v1';

  final SharedPreferences _prefs;

  @override
  Future<SessionData?> read() async {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return SessionData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await clear(); // dado corrompido: trata como deslogado
      return null;
    }
  }

  @override
  Future<void> write(SessionData session) =>
      _prefs.setString(key, jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _prefs.remove(key);
}

/// Sessão só em memória (testes).
class InMemorySessionStorage implements SessionStorage {
  InMemorySessionStorage([this._session]);

  SessionData? _session;

  @override
  Future<SessionData?> read() async => _session;

  @override
  Future<void> write(SessionData session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}
