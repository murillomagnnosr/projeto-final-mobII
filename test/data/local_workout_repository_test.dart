import 'package:diario_treinos/data/repositories/local_workout_repository.dart';
import 'package:diario_treinos/data/storage/key_value_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late LocalWorkoutRepository repository;

  setUp(() => repository = newRepository());

  test('começa vazio', () async {
    expect(await repository.getExercises(), isEmpty);
    expect(await repository.getLogs(), isEmpty);
  });

  test('lista exercícios em ordem alfabética e faz upsert', () async {
    await repository.saveExercise(exercise('1', 'Supino'));
    await repository.saveExercise(exercise('2', 'agachamento'));
    await repository.saveExercise(exercise('1', 'Supino reto'));

    final names = (await repository.getExercises()).map((e) => e.name);
    expect(names, ['agachamento', 'Supino reto']);
  });

  test('filtra registros por exercício e ordena por data', () async {
    await repository.saveLog(log('a', 'e1', DateTime(2026, 3, 10), [(5, 50)]));
    await repository.saveLog(log('b', 'e1', DateTime(2026, 3, 1), [(5, 45)]));
    await repository.saveLog(log('c', 'e2', DateTime(2026, 3, 5), [(5, 20)]));

    final logs = await repository.getLogs(exerciseId: 'e1');
    expect(logs.map((l) => l.id), ['b', 'a']);
    expect((await repository.getLogs()).length, 3);
  });

  test('excluir exercício apaga também o histórico dele', () async {
    await repository.saveExercise(exercise('e1', 'Supino'));
    await repository.saveExercise(exercise('e2', 'Remada'));
    await repository.saveLog(log('a', 'e1', DateTime(2026), [(5, 50)]));
    await repository.saveLog(log('b', 'e2', DateTime(2026), [(5, 50)]));

    await repository.deleteExercise('e1');

    expect((await repository.getExercises()).map((e) => e.id), ['e2']);
    expect((await repository.getLogs()).map((l) => l.id), ['b']);
  });

  test('persiste no storage (sobrevive a uma nova instância)', () async {
    final storage = InMemoryStorage();
    await LocalWorkoutRepository(storage)
        .saveExercise(exercise('e1', 'Supino'));
    final reopened = LocalWorkoutRepository(storage);
    expect((await reopened.getExercises()).single.name, 'Supino');
  });
}
