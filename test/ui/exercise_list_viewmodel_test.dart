import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/models/exercise.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/ui/exercise_list/exercise_list_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late InMemoryWorkoutRepository repository;
  late ExerciseListViewModel vm;

  setUp(() {
    repository = newRepository();
    vm = ExerciseListViewModel(
      repository,
      newId: sequentialIds(),
      clock: () => DateTime(2026, 11, 27),
    );
  });

  test('isEmpty só depois de carregar', () async {
    expect(vm.isEmpty, isFalse);
    await vm.load();
    expect(vm.isEmpty, isTrue);
  });

  test('adiciona exercício e valida nome vazio/duplicado', () async {
    await vm.load();
    expect(await vm.addExercise('   ', MuscleGroup.peito), isNotNull);
    expect(await vm.addExercise(' Supino reto ', MuscleGroup.peito), isNull);
    expect(vm.summaries.single.exercise.name, 'Supino reto');
    expect(
      await vm.addExercise('supino RETO', MuscleGroup.peito),
      'Já existe um exercício com esse nome.',
    );
    expect(vm.summaries, hasLength(1));
  });

  test('resumo traz último treino e variação de carga', () async {
    await repository.saveExercise(exercise('e1', 'Supino'));
    await repository.saveLog(log('a', 'e1', DateTime(2026, 3, 1), [(8, 60)]));
    await repository.saveLog(log('b', 'e1', DateTime(2026, 3, 8), [(8, 62.5)]));

    await vm.load();

    final summary = vm.summaries.single;
    expect(summary.logCount, 2);
    expect(summary.lastLog!.id, 'b');
    expect(summary.lastChange, 2.5);
    expect(vm.totalLogs, 2);
  });

  test('semana de segunda a sexta com a combinação de cada dia', () async {
    await repository.saveExercise(
      exercise('e1', 'Supino', MuscleGroup.peito, DateTime.monday),
    );
    await repository.saveExercise(
      exercise('e2', 'Tríceps', MuscleGroup.triceps, DateTime.monday),
    );
    await repository.saveExercise(
      exercise('e3', 'Remada', MuscleGroup.costas, DateTime.tuesday),
    );
    await repository.saveExercise(exercise('e4', 'Prancha'));
    await repository.saveLog(log('a', 'e1', DateTime(2026, 11, 23), [(8, 50)]));
    await vm.load();

    expect(vm.week.map((d) => d.weekday), [1, 2, 3, 4, 5]);
    final monday = vm.dayPlan(DateTime.monday);
    expect(monday.exercises.map((e) => e.name), ['Supino', 'Tríceps']);
    expect(monday.combination, 'Peito + Tríceps');
    expect(monday.lastSession, DateTime(2026, 11, 23));
    expect(monday.lastLogs.keys, ['e1']);
    expect(vm.dayPlan(DateTime.wednesday).isEmpty, isTrue);
    expect(vm.unassigned.map((s) => s.exercise.name), ['Prancha']);
    // O relógio do teste (27/11/2026) é uma sexta.
    expect(vm.dayPlan(DateTime.friday).isToday, isTrue);
  });

  test(
    'equilíbrio: poucos exercícios aceitam 1 de diferença; dica para mover',
    () async {
      for (final (id, day) in [('a', 1), ('b', 1), ('c', 1), ('d', 2)]) {
        await repository.saveExercise(
          exercise(id, 'Ex $id', MuscleGroup.peito, day),
        );
      }
      await vm.load();

      var balance = vm.balance;
      expect(balance.counts, {1: 3, 2: 1, 3: 0, 4: 0, 5: 0});
      expect(balance.isBalanced, isFalse);
      expect(
        balance.suggestion,
        'Mova um exercício de Segunda (3) para Quarta (0).',
      );
      expect(vm.suggestedWeekday, DateTime.wednesday);

      // Distribuição manual: um por dia fica justo.
      await vm.moveExercise('a', DateTime.wednesday);
      await vm.moveExercise('b', DateTime.thursday);
      await vm.moveExercise('c', DateTime.friday);
      balance = vm.balance;
      expect(balance.counts, {1: 0, 2: 1, 3: 1, 4: 1, 5: 1});
      expect(balance.isBalanced, isTrue);
      expect(balance.suggestion, isNull);
    },
  );

  test('situação de cada dia na semana atual e próximo treino', () async {
    for (final (id, day) in [('m', 1), ('t', 2), ('w', 3), ('h', 4)]) {
      await repository.saveExercise(
        exercise(id, 'Ex $id', MuscleGroup.peito, day),
      );
    }
    // Segunda desta semana feita; terça só na semana passada.
    await repository.saveLog(log('a', 'm', DateTime(2026, 11, 23), [(8, 50)]));
    await repository.saveLog(log('b', 't', DateTime(2026, 11, 17), [(8, 50)]));

    // Quarta-feira, 25/11/2026.
    final wednesday = ExerciseListViewModel(
      repository,
      newId: sequentialIds(),
      clock: () => DateTime(2026, 11, 25, 18),
    );
    await wednesday.load();

    expect(wednesday.weekStart, DateTime(2026, 11, 23));
    expect(wednesday.week.map((d) => d.status), [
      DayStatus.done,
      DayStatus.pending,
      DayStatus.today,
      DayStatus.upcoming,
      DayStatus.rest,
    ]);
    expect(wednesday.doneThisWeek, 1);
    expect(wednesday.trainingDays, 4);
    expect(wednesday.nextPlan.weekday, DateTime.wednesday);

    // No sábado o próximo treino é o de segunda.
    final saturday = ExerciseListViewModel(
      repository,
      newId: sequentialIds(),
      clock: () => DateTime(2026, 11, 28),
    );
    await saturday.load();
    expect(saturday.nextPlan.weekday, DateTime.monday);
    expect(saturday.dayPlan(DateTime.thursday).status, DayStatus.pending);
  });

  test('exercícios do dia seguem a ordem de cadastro, não o nome', () async {
    Exercise at(String id, String name, int minute) => Exercise(
      id: id,
      name: name,
      muscleGroup: MuscleGroup.peito,
      createdAt: DateTime(2026, 1, 1, 8, minute),
      weekday: DateTime.monday,
    );
    await repository.saveExercise(at('c', 'Crossover na polia', 3));
    await repository.saveExercise(at('a', 'Supino reto com barra', 0));
    await repository.saveExercise(at('b', 'Supino inclinado', 1));
    await vm.load();

    expect(vm.dayPlan(DateTime.monday).exercises.map((e) => e.id), [
      'a',
      'b',
      'c',
    ]);
  });

  test('tolerância proporcional: metade da média, no mínimo 1', () {
    // Divisão do usuário: 7/8/9/6/8 → média 7,6, aceita até 4 → justa.
    const usuario = WeekBalance({1: 7, 2: 8, 3: 9, 4: 6, 5: 8});
    expect(usuario.tolerance, 4);
    expect(usuario.isBalanced, isTrue);

    // Um dia vazio no meio de dias cheios continua desequilibrado.
    const diaVazio = WeekBalance({1: 9, 2: 9, 3: 9, 4: 9, 5: 0});
    expect(diaVazio.isBalanced, isFalse);
    expect(
      diaVazio.suggestion,
      'Mova um exercício de Segunda (9) para Sexta (0).',
    );

    // Semana sem exercícios é trivialmente justa.
    const vazia = WeekBalance({1: 0, 2: 0, 3: 0, 4: 0, 5: 0});
    expect(vazia.tolerance, 1);
    expect(vazia.isBalanced, isTrue);
  });

  test('cadastrar já no dia escolhido e tirar do plano', () async {
    await vm.load();
    expect(
      await vm.addExercise('Leg press', MuscleGroup.pernas, weekday: 3),
      isNull,
    );
    final created = vm.summaries.single.exercise;
    expect(created.weekday, 3);

    expect(await vm.moveExercise(created.id, null), isNull);
    expect(vm.summaries.single.exercise.weekday, isNull);
    expect(vm.unassigned, hasLength(1));

    // Dia fora de segunda a sexta é tratado como "sem dia".
    await vm.addExercise('Corrida', MuscleGroup.outro, weekday: 6);
    expect(
      vm.summaries
          .firstWhere((s) => s.exercise.name == 'Corrida')
          .exercise
          .weekday,
      isNull,
    );
  });

  test('falha de rede vira mensagem de erro na tela', () async {
    repository.failWith = const ApiException('Sem conexão com o servidor.');
    await vm.load();
    expect(vm.error, 'Sem conexão com o servidor.');
    expect(vm.isEmpty, isFalse);
    expect(vm.isLoading, isFalse);

    repository.failWith = null;
    await vm.load();
    expect(vm.error, isNull);
    expect(vm.isEmpty, isTrue);
  });

  test('erro do servidor ao salvar/excluir volta como mensagem', () async {
    await repository.saveExercise(exercise('e1', 'Supino'));
    await vm.load();
    repository.failWith = const ApiException('Erro 500 no servidor.');
    expect(
      await vm.addExercise('Remada', MuscleGroup.costas),
      'Erro 500 no servidor.',
    );
    expect(await vm.deleteExercise('e1'), 'Erro 500 no servidor.');
  });

  test('recorde, evolução e ranking para a aba Recordes', () async {
    await repository.saveExercise(exercise('e1', 'Supino', MuscleGroup.peito));
    await repository.saveExercise(exercise('e2', 'Rosca', MuscleGroup.biceps));
    await repository.saveExercise(exercise('e3', 'Remada', MuscleGroup.costas));
    // Supino: 50 → 60 (+20%), com pico de 62,5 no meio.
    await repository.saveLog(log('a', 'e1', DateTime(2026, 3, 1), [(8, 50)]));
    await repository.saveLog(log('b', 'e1', DateTime(2026, 3, 8), [(5, 62.5)]));
    await repository.saveLog(log('c', 'e1', DateTime(2026, 3, 15), [(8, 60)]));
    // Rosca: 10 → 15 (+50%).
    await repository.saveLog(log('d', 'e2', DateTime(2026, 3, 1), [(10, 10)]));
    await repository.saveLog(log('e', 'e2', DateTime(2026, 3, 8), [(10, 15)]));
    // Remada sem treinos: fora do ranking.

    await vm.load();

    final supino = vm.summaries.firstWhere((s) => s.exercise.id == 'e1');
    expect(supino.personalRecord, 62.5);
    expect(supino.progressPercent, closeTo(20, 0.001));
    expect(vm.progressRanking.map((s) => s.exercise.name), ['Rosca', 'Supino']);
    expect(vm.mostTrainedGroup, MuscleGroup.peito); // 3 treinos x 2
  });

  test('exercício com um treino vai para o fim do ranking', () async {
    await repository.saveExercise(exercise('e1', 'Supino'));
    await repository.saveExercise(exercise('e2', 'Rosca', MuscleGroup.biceps));
    await repository.saveLog(log('a', 'e1', DateTime(2026, 3, 1), [(8, 50)]));
    await repository.saveLog(log('b', 'e2', DateTime(2026, 3, 1), [(8, 10)]));
    await repository.saveLog(log('c', 'e2', DateTime(2026, 3, 8), [(8, 9)]));
    await vm.load();

    expect(vm.progressRanking.map((s) => s.exercise.id), ['e2', 'e1']);
    expect(vm.progressRanking.last.progressPercent, isNull);
  });

  test('sem treinos não há grupo mais treinado', () async {
    await repository.saveExercise(exercise('e1', 'Supino'));
    await vm.load();
    expect(vm.mostTrainedGroup, isNull);
    expect(vm.progressRanking, isEmpty);
  });
}
