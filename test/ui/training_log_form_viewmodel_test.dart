import 'package:diario_treinos/data/models/training_log.dart';
import 'package:diario_treinos/data/repositories/local_workout_repository.dart';
import 'package:diario_treinos/ui/training_log_form/training_log_form_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late LocalWorkoutRepository repository;
  final today = DateTime(2026, 11, 27, 15, 30);

  setUp(() => repository = newRepository());

  TrainingLogFormViewModel newForm({
    TrainingLog? initial,
    TrainingLog? lastLog,
  }) => TrainingLogFormViewModel(
    repository,
    exerciseId: 'e1',
    initial: initial,
    lastLog: lastLog,
    newId: sequentialIds(),
    clock: () => today,
  );

  test('novo registro começa com uma série vazia e a data de hoje', () {
    final vm = newForm();
    expect(vm.sets, hasLength(1));
    expect(vm.date, DateTime(2026, 11, 27));
    expect(vm.isEditing, isFalse);
    expect(vm.prefilledFromLastLog, isFalse);
  });

  test('pré-preenche com o último treino', () {
    final last = log('x', 'e1', DateTime(2026, 11, 20), [(10, 62.5), (8, 65)]);
    final vm = newForm(lastLog: last);
    expect(vm.prefilledFromLastLog, isTrue);
    expect(vm.sets.map((s) => '${s.reps}x${s.weight}'), ['10x62,5', '8x65']);
  });

  test('não salva com séries inválidas e mostra erros', () async {
    final vm = newForm();
    expect(vm.repsError(vm.sets.first.key), isNull); // antes de enviar
    expect(await vm.save(), isFalse);
    expect(vm.error, isNotNull);
    expect(vm.repsError(vm.sets.first.key), 'Inválido');
    expect(await repository.getLogs(), isEmpty);
  });

  test('salva séries aceitando vírgula decimal', () async {
    final vm = newForm();
    final first = vm.sets.first.key;
    vm.updateReps(first, '10');
    vm.updateWeight(first, '62,5');
    vm.addSet(); // copia a série anterior
    vm.updateReps(vm.sets.last.key, '8');
    vm.setNotes('  boa sessão ');

    expect(vm.previewVolume, 10 * 62.5 + 8 * 62.5);
    expect(await vm.save(), isTrue);

    final saved = (await repository.getLogs()).single;
    expect(saved.exerciseId, 'e1');
    expect(saved.sets.map((s) => (s.reps, s.weightKg)), [
      (10, 62.5),
      (8, 62.5),
    ]);
    expect(saved.notes, 'boa sessão');
    expect(saved.date, DateTime(2026, 11, 27));
  });

  test('edição mantém o id e não remove a última série', () async {
    final existing = log('l1', 'e1', DateTime(2026, 11, 1), [(5, 100)]);
    final vm = newForm(initial: existing);
    expect(vm.isEditing, isTrue);
    expect(vm.canRemoveSet, isFalse);
    vm.removeSet(vm.sets.first.key);
    expect(vm.sets, hasLength(1));

    vm.updateWeight(vm.sets.first.key, '105');
    expect(await vm.save(), isTrue);
    final saved = (await repository.getLogs()).single;
    expect(saved.id, 'l1');
    expect(saved.maxWeight, 105);
  });

  test('rejeita data no futuro', () async {
    final vm = newForm();
    vm.updateReps(vm.sets.first.key, '5');
    vm.updateWeight(vm.sets.first.key, '50');
    vm.setDate(DateTime(2026, 12, 25));
    expect(await vm.save(), isFalse);
    expect(vm.error, 'A data não pode estar no futuro.');
  });
}
