import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Onde fica guardada a escolha de tema (claro, escuro ou do celular).
abstract interface class ThemeStorage {
  /// Escolha salva; `null` quando o usuário nunca escolheu.
  ThemeMode? read();
  Future<void> write(ThemeMode mode);
}

/// Guarda o tema no aparelho com `shared_preferences` (vale para todas as
/// contas, como uma configuração do app).
class SharedPreferencesThemeStorage implements ThemeStorage {
  SharedPreferencesThemeStorage(this._prefs);

  static const key = 'diario_treinos.theme_mode.v1';

  final SharedPreferences _prefs;

  @override
  ThemeMode? read() {
    final raw = _prefs.getString(key);
    for (final mode in ThemeMode.values) {
      if (mode.name == raw) return mode;
    }
    return null; // nunca escolhido ou valor desconhecido
  }

  @override
  Future<void> write(ThemeMode mode) => _prefs.setString(key, mode.name);
}

/// Tema só em memória (testes e padrão quando nada é injetado).
class InMemoryThemeStorage implements ThemeStorage {
  InMemoryThemeStorage([this._mode]);

  ThemeMode? _mode;

  @override
  ThemeMode? read() => _mode;

  @override
  Future<void> write(ThemeMode mode) async => _mode = mode;
}
