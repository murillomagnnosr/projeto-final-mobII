import 'package:diario_treinos/app.dart';
import 'package:diario_treinos/data/api/api_client.dart';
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
    await repository.saveExercise(exercise('e1', 'Supino reto'));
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
    expect(find.text('Nenhum exercício ainda'), findsOneWidget);
  });

  testWidgets('cadastra exercício e registra um treino', (tester) async {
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
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Leg press'), findsOneWidget);

    await tester.tap(find.text('Leg press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar treino'));
    await tester.pumpAndSettle();

    // Campos do DS: localizados pela fieldKey de cada série (a 1ª é a 0).
    await tester.enterText(find.byKey(const ValueKey('reps-0')), '12');
    await tester.enterText(find.byKey(const ValueKey('weight-0')), '150');
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();

    expect(find.textContaining('12 × 150 kg'), findsOneWidget);
    expect(find.text('150 kg'), findsOneWidget); // recorde
  });
}

/// Tela de celular alta para que todos os itens da lista sejam construídos.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}
