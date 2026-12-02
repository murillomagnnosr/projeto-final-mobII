import 'package:flutter/widgets.dart';

/// Estado de navegação do app logado: qual aba está aberta e o atalho
/// "Início".
///
/// Fica acima do `MaterialApp` (em `app.dart`) para que as telas empilhadas
/// por cima das abas — detalhe do exercício, registro de treino — também
/// consigam voltar ao início.
class AppNavigation extends ChangeNotifier {
  AppNavigation(this._navigatorKey);

  static const int homeTab = 0;

  final GlobalKey<NavigatorState> _navigatorKey;
  int _tab = homeTab;

  int get tab => _tab;
  bool get isHome => _tab == homeTab;

  void selectTab(int index) {
    if (index == _tab) return;
    _tab = index;
    notifyListeners();
  }

  /// Fecha as telas abertas por cima das abas e mostra a aba Treinos.
  void goHome() {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    selectTab(homeTab);
  }

  /// Volta ao estado inicial (usado quando a sessão termina).
  void reset() {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (_tab != homeTab) {
      _tab = homeTab;
      notifyListeners();
    }
  }
}
