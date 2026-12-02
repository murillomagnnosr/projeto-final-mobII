import 'package:diario_treinos/ui/navigation/app_navigation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // O GlobalKey do navegador precisa do binding do Flutter.
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppNavigation nav;

  setUp(() => nav = AppNavigation(GlobalKey<NavigatorState>()));

  test('começa em Treinos, sem para onde voltar', () {
    expect(nav.tab, AppNavigation.homeTab);
    expect(nav.canGoBackTab, isFalse);
    expect(nav.backTab(), isFalse);
  });

  test('Voltar refaz o caminho das abas até Treinos', () {
    nav
      ..selectTab(2) // Perfil
      ..selectTab(1); // Recordes
    expect(nav.backTab(), isTrue);
    expect(nav.tab, 2);
    expect(nav.backTab(), isTrue);
    expect(nav.tab, AppNavigation.homeTab);
    expect(nav.canGoBackTab, isFalse);
  });

  test('ir para Treinos zera o histórico', () {
    nav
      ..selectTab(1)
      ..selectTab(2)
      ..selectTab(AppNavigation.homeTab);
    expect(nav.canGoBackTab, isFalse);
  });

  test('a mesma aba não se repete no histórico', () {
    nav
      ..selectTab(1)
      ..selectTab(2)
      ..selectTab(1)
      ..selectTab(2);
    nav.backTab();
    expect(nav.tab, 1);
    nav.backTab();
    expect(nav.tab, AppNavigation.homeTab);
  });

  test('reset volta para Treinos e limpa o histórico', () {
    nav
      ..selectTab(1)
      ..selectTab(2)
      ..reset();
    expect(nav.tab, AppNavigation.homeTab);
    expect(nav.canGoBackTab, isFalse);
  });

  test('notifica a tela a cada mudança de aba', () {
    var notificacoes = 0;
    nav.addListener(() => notificacoes++);
    nav
      ..selectTab(1)
      ..selectTab(1) // mesma aba: não notifica
      ..backTab();
    expect(notificacoes, 2);
  });
}
