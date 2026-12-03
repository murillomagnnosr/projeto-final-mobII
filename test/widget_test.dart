import 'package:design_system_ponto/design_system.dart';
import 'package:diario_treinos/app.dart';
import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('lista vinda do repositório → detalhe com gráfico', (
    tester,
  ) async {
    useTallScreen(tester);
    final repository = newRepository();
    await repository.saveExercise(
      exercise('e1', 'Supino reto', MuscleGroup.peito, DateTime.monday),
    );
    for (var week = 0; week < 4; week++) {
      await repository.saveLog(
        log('l$week', 'e1', DateTime(2026, 11, 1 + week * 7), [
          (10, 50.0 + week * 2.5),
        ]),
      );
    }
    await tester.pumpWidget(
      DiarioTreinosApp(
        session: await newSession(),
        workoutRepository: repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Supino reto'), findsOneWidget);
    expect(find.textContaining('4 treinos registrados'), findsOneWidget);

    await tester.tap(find.text('Supino reto'));
    await tester.pumpAndSettle();

    expect(find.text('Gráfico de evolução'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('57,5 kg'), findsOneWidget); // recorde

    await tester.tap(find.text('Volume'));
    await tester.pumpAndSettle();
    expect(
      find.text('Soma de repetições × carga de todas as séries.'),
      findsOneWidget,
    );
  });

  testWidgets('servidor fora do ar mostra erro e permite tentar de novo', (
    tester,
  ) async {
    useTallScreen(tester);
    final repository = newRepository()
      ..failWith = const ApiException('Sem conexão com o servidor.');
    await tester.pumpWidget(
      DiarioTreinosApp(
        session: await newSession(),
        workoutRepository: repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar'), findsOneWidget);
    expect(find.textContaining('Sem conexão com o servidor.'), findsOneWidget);

    repository.failWith = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Monte sua semana de treino'), findsOneWidget);
  });

  testWidgets('cadastra exercício num dia e registra o treino do dia', (
    tester,
  ) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      DiarioTreinosApp(
        session: await newSession(),
        workoutRepository: newRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('exercise-name-field')),
      'Leg press',
    );
    await tester.tap(find.text('Pernas'));
    // Distribuição manual: escolhe quarta (o dia sugerido seria segunda).
    await tester.tap(find.byKey(const ValueKey('weekday-3')));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    // O exercício aparece no cartão de quarta, com a combinação do dia.
    final quarta = find.byKey(const ValueKey('day-3'));
    expect(
      find.descendant(of: quarta, matching: find.text('Leg press')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: quarta, matching: find.text('Pernas')),
      findsOneWidget,
    );

    // Registro por dia: Quarta → Registrar treino de quarta.
    await tester.tap(find.byKey(const ValueKey('day-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar treino'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(DsTextField).at(0), '12');
    await tester.enterText(find.byType(DsTextField).at(1), '150');
    await tester.pump();
    expect(find.text('Volume: 1.800 kg'), findsOneWidget);
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();

    // De volta à tela do dia; o exercício mostra o treino salvo.
    expect(find.text('Exercícios do dia'), findsOneWidget);
    await tester.tap(find.text('Leg press'));
    await tester.pumpAndSettle();
    expect(find.text('Treina na Quarta'), findsOneWidget);
    expect(find.textContaining('12 × 150 kg'), findsOneWidget);
    expect(find.text('150 kg'), findsOneWidget); // recorde
  });

  testWidgets('DsNavigationBar troca entre Treinos, Recordes e Perfil', (
    tester,
  ) async {
    useTallScreen(tester);
    final repository = newRepository();
    await repository.saveExercise(
      exercise('e1', 'Supino reto', MuscleGroup.peito, DateTime.monday),
    );
    await repository.saveExercise(
      exercise('e2', 'Rosca direta', MuscleGroup.biceps, DateTime.tuesday),
    );
    await repository.saveLog(log('a', 'e1', DateTime(2026, 11, 1), [(8, 50)]));
    await repository.saveLog(log('b', 'e1', DateTime(2026, 11, 8), [(8, 60)]));
    await repository.saveLog(log('c', 'e2', DateTime(2026, 11, 1), [(8, 10)]));
    await tester.pumpWidget(
      DiarioTreinosApp(
        session: await newSession(),
        workoutRepository: repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DsNavigationBar), findsOneWidget);
    expect(find.text('Diário de Treinos'), findsOneWidget);

    await tester.tap(find.text('Recordes'));
    await tester.pumpAndSettle();
    expect(find.text('Maior evolução'), findsOneWidget);
    expect(find.text('Ranking de evolução'), findsOneWidget);
    expect(find.text('+20%'), findsWidgets); // 50 → 60 kg
    expect(find.text('Recorde 60 kg'), findsOneWidget);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Murillo'), findsOneWidget);
    expect(find.text('Mais treinado: Peito'), findsOneWidget);
    expect(find.text('3 treinos'), findsOneWidget);

    await tester.tap(find.text('Treinos'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Murillo!'), findsOneWidget);
  });
}

/// Tela de celular alta para que todos os itens da lista sejam construídos.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}
