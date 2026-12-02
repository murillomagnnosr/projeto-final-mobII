import 'package:flutter/widgets.dart';

/// Estado de navegação do app logado: qual aba está aberta, o histórico de
/// abas (para o "Voltar") e o atalho "Início".
///
/// Fica acima do `MaterialApp` (em `app.dart`) para que as telas empilhadas
/// por cima das abas — detalhe do exercício, registro de treino — também
/// consigam voltar ao início.
class AppNavigation extends ChangeNotifier {
  AppNavigation(this._navigatorKey);

  static const int homeTab = 0;

  final GlobalKey<NavigatorState> _navigatorKey;
  int _tab = homeTab;

  /// Abas visitadas antes da atual, da mais antiga para a mais recente.
  final List<int> _history = [];

  int get tab => _tab;
  bool get isHome => _tab == homeTab;

  /// Há aba anterior para onde voltar (fora da aba Treinos, sempre há).
  bool get canGoBackTab => _history.isNotEmpty || !isHome;

  void selectTab(int index) {
    if (index == _tab) return;
    // Voltar para a aba Treinos zera o caminho: ela é o início.
    if (index == homeTab) {
      _history.clear();
    } else {
      _history
        ..remove(index)
        ..add(_tab);
    }
    _tab = index;
    notifyListeners();
  }

  /// "Voltar" entre abas: vai para a aba anterior; sem histórico, para
  /// Treinos. Retorna `false` se já está em Treinos (nada a voltar).
  bool backTab() {
    if (!canGoBackTab) return false;
    _tab = _history.isEmpty ? homeTab : _history.removeLast();
    if (_tab == homeTab) _history.clear();
    notifyListeners();
    return true;
  }

  /// Fecha as telas abertas por cima das abas e mostra a aba Treinos.
  void goHome() {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    selectTab(homeTab);
  }

  /// Volta ao estado inicial (usado quando a sessão termina).
  void reset() {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    _history.clear();
    if (_tab != homeTab) {
      _tab = homeTab;
      notifyListeners();
    }
  }
}
