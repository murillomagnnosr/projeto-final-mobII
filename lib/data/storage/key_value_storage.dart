import 'package:shared_preferences/shared_preferences.dart';

/// Abstração mínima de armazenamento chave/valor.
///
/// Permite trocar o `shared_preferences` por uma implementação em memória
/// nos testes, sem que o repositório saiba a diferença.
abstract interface class KeyValueStorage {
  String? read(String key);
  Future<void> write(String key, String value);
}

/// Armazenamento persistente no dispositivo.
class SharedPreferencesStorage implements KeyValueStorage {
  SharedPreferencesStorage(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }
}

/// Armazenamento volátil, usado em testes.
class InMemoryStorage implements KeyValueStorage {
  final Map<String, String> _data = {};

  @override
  String? read(String key) => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}
