import 'package:flutter/material.dart';

import '../../data/settings/theme_storage.dart';

/// ViewModel da aparência: o padrão é seguir o tema do celular
/// ([ThemeMode.system]); o usuário pode fixar claro ou escuro no Perfil.
class ThemeController extends ChangeNotifier {
  ThemeController([ThemeStorage? storage])
    : _storage = storage ?? InMemoryThemeStorage() {
    _mode = _storage.read() ?? ThemeMode.system;
  }

  final ThemeStorage _storage;
  late ThemeMode _mode;

  ThemeMode get mode => _mode;

  /// Rótulo da opção, como aparece no seletor.
  static String label(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Do celular',
    ThemeMode.light => 'Claro',
    ThemeMode.dark => 'Escuro',
  };

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _storage.write(mode);
  }
}
