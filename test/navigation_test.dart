// Botões de navegação: Voltar, Início e Sair, nas abas e nas telas internas.
import 'package:design_system_ponto/design_system.dart';
import 'package:diario_treinos/app.dart';
import 'package:diario_treinos/data/auth/auth_session.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/ui/navigation/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late AuthSession session;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repository = newRepository();
    await repository.saveExercise(
      exercise('e1', 'Supino reto', MuscleGroup.peito, DateTime.monday),
    );
    await repository.saveExercise(
      exercise('e2', 'Rosca direta', MuscleGroup.biceps, DateTime.tuesday),
    );
    await repository.saveLog(log('a', 'e1', DateTime(2026, 11, 1), [(8, 50)]));
    await repository.saveLog(log('b', 'e1', DateTime(2026, 11, 8), [(8, 60)]));
    session = await newSession();
    await tester.pumpWidget(
      DiarioTreinosApp(session: session, workoutRepository: repository),
    );
    await tester.pumpAndSettle();
  }

  int selectedTab(WidgetTester tester) => tester
      .widget<DsNavigationBar>(find.byType(DsNavigationBar))
      .selectedIndex;

  testWidgets('na aba Treinos só aparece Sair; nas outras, Início e Sair', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byTooltip('Sair'), findsOneWidget);
    expect(find.byTooltip('Início'), findsNothing);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Início'), findsOneWidget);

    await tester.tap(find.byTooltip('Início'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), AppNavigation.homeTab);
    expect(find.text('Olá, Murillo!'), findsOneWidget);
  });

  testWidgets('Voltar sai do detalhe para a tela anterior', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Recordes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto').last);
    await tester.pumpAndSettle();
    expect(find.text('Gráfico de evolução'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Gráfico de evolução'), findsNothing);
    expect(selectedTab(tester), 1, reason: 'continua na aba Recordes');
  });

  testWidgets('Início, de dentro do registro de treino, volta para Treinos', (
    tester,
  ) async {
    await pumpApp(tester);
    // Registro agora é pelo dia: Treinos → Segunda → Registrar treino.
    await tester.tap(find.byKey(const ValueKey('day-1')));
    await tester.pumpAndSettle();
    expect(find.text('Exercícios do dia'), findsOneWidget);
    await tester.tap(find.text('Registrar treino'));
    await tester.pumpAndSettle();
    expect(find.text('Salvar treino'), findsOneWidget);

    await tester.tap(find.byTooltip('Início'));
    await tester.pumpAndSettle();
    expect(find.text('Salvar treino'), findsNothing);
    expect(find.text('Exercícios do dia'), findsNothing);
    expect(find.text('Gráfico de evolução'), findsNothing);
    expect(selectedTab(tester), AppNavigation.homeTab);
    expect(find.text('Olá, Murillo!'), findsOneWidget);
  });

  testWidgets('Sair, de uma tela interna, pede confirmação e vai ao login', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Supino reto'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Sair da conta?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(session.isSignedIn, isTrue);
    expect(find.text('Gráfico de evolução'), findsOneWidget);

    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();
    expect(session.isSignedIn, isFalse);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('depois de sair numa aba, o próximo login abre em Treinos', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();

    await session.login('murillo', '123456');
    await tester.pumpAndSettle();
    expect(selectedTab(tester), AppNavigation.homeTab);
  });

  testWidgets('seta Voltar das abas refaz o caminho até Treinos', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recordes'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 2, reason: 'volta para Perfil');

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), AppNavigation.homeTab);
    expect(
      find.byTooltip('Voltar'),
      findsNothing,
      reason: 'Treinos é o início',
    );
  });

  testWidgets('botão ◁ do Android volta de aba em vez de fechar o app', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Recordes'));
    await tester.pumpAndSettle();

    // Simula o botão Voltar do sistema.
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue, reason: 'o app tratou o Voltar, não fechou');
    expect(selectedTab(tester), AppNavigation.homeTab);

    // Num detalhe, o ◁ do Android fecha a tela e mantém a aba.
    await tester.tap(find.text('Supino reto'));
    await tester.pumpAndSettle();
    expect(find.text('Gráfico de evolução'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Gráfico de evolução'), findsNothing);
    expect(selectedTab(tester), AppNavigation.homeTab);
  });
}
