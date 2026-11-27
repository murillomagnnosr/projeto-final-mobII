import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/data/repositories/local_workout_repository.dart';
import 'package:diario_treinos/data/sample/sample_data.dart';
import 'package:diario_treinos/ui/exercise_list/exercise_list_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late LocalWorkoutRepository repository;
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

  test('filtra por grupo muscular e limpa filtro inválido', () async {
    await repository.saveExercise(exercise('e1', 'Supino', MuscleGroup.peito));
    await repository.saveExercise(exercise('e2', 'Remada', MuscleGroup.costas));
    await vm.load();

    expect(vm.availableGroups, [MuscleGroup.peito, MuscleGroup.costas]);
    vm.selectFilter(MuscleGroup.costas);
    expect(vm.visibleSummaries.map((s) => s.exercise.name), ['Remada']);

    await vm.deleteExercise('e2');
    expect(vm.filter, isNull);
    expect(vm.visibleSummaries.map((s) => s.exercise.name), ['Supino']);
  });

  test('carrega dados de exemplo', () async {
    await vm.loadSampleData();
    expect(vm.summaries, hasLength(5));
    expect(vm.totalLogs, 5 * SampleData.weeks);
    expect(vm.isLoading, isFalse);
  });
}
