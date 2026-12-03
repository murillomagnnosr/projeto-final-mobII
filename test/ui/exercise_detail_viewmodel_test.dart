import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/data/models/progress_metric.dart';
import 'package:diario_treinos/ui/exercise_detail/exercise_detail_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late InMemoryWorkoutRepository repository;
  late ExerciseDetailViewModel vm;

  setUp(() async {
    repository = newRepository();
    final supino = exercise('e1', 'Supino');
    await repository.saveExercise(supino);
    await repository.saveExercise(exercise('e2', 'Remada'));
    await repository.saveLog(
      log('a', 'e1', DateTime(2026, 3, 1), [(10, 50), (10, 50)]),
    );
    await repository.saveLog(log('b', 'e1', DateTime(2026, 3, 8), [(8, 60)]));
    await repository.saveLog(log('c', 'e1', DateTime(2026, 3, 15), [(10, 55)]));
    vm = ExerciseDetailViewModel(repository, supino);
    await vm.load();
  });

  test('histórico do mais recente ao mais antigo', () {
    expect(vm.history.map((l) => l.id), ['c', 'b', 'a']);
    expect(vm.lastLog!.id, 'c');
    expect(vm.sessionCount, 3);
  });

  test('pontos do gráfico seguem a métrica escolhida', () {
    expect(vm.points.map((p) => p.value), [50, 60, 55]);
    vm.selectMetric(ProgressMetric.volume);
    expect(vm.points.map((p) => p.value), [1000, 480, 550]);
    expect(vm.points.first.date, DateTime(2026, 3, 1));
  });

  test('recorde e evolução percentual', () {
    expect(vm.personalRecord, 60);
    expect(vm.personalRecordLogId, 'b');
    expect(vm.progressPercent, closeTo(10, 0.001)); // 50 → 55
    vm.selectMetric(ProgressMetric.volume);
    expect(vm.progressPercent, closeTo(-45, 0.001)); // 1000 → 550
  });

  test('excluir e desfazer exclusão de um treino', () async {
    final removed = vm.history.first;
    await vm.deleteLog(removed.id);
    expect(vm.sessionCount, 2);
    expect(await repository.getLogs(exerciseId: 'e1'), hasLength(2));

    await vm.restoreLog(removed);
    expect(vm.sessionCount, 3);
  });

  test('editar exercício valida nome duplicado', () async {
    expect(
      await vm.updateExercise('remada', MuscleGroup.peito, null),
      'Já existe um exercício com esse nome.',
    );
    expect(
      await vm.updateExercise('Supino inclinado', MuscleGroup.peito, 1),
      isNull,
    );
    expect(vm.exercise.name, 'Supino inclinado');
    expect(vm.exercise.weekday, 1, reason: 'o dia também é salvo');
    final saved = await repository.getExercises();
    expect(saved.map((e) => e.name), contains('Supino inclinado'));
  });

  test('sem treinos não há recorde nem evolução', () async {
    final empty = ExerciseDetailViewModel(repository, exercise('e2', 'Remada'));
    await empty.load();
    expect(empty.hasLogs, isFalse);
    expect(empty.personalRecord, isNull);
    expect(empty.progressPercent, isNull);
    expect(empty.points, isEmpty);
  });

  test(
    'se o servidor recusar a exclusão, o treino volta para a lista',
    () async {
      repository.failWith = const ApiException('Sem conexão com o servidor.');
      final error = await vm.deleteLog('c');
      expect(error, 'Sem conexão com o servidor.');

      repository.failWith = null;
      await vm.load();
      expect(vm.history.map((l) => l.id), ['c', 'b', 'a']);
    },
  );
}
