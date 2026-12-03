import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/ui/day_workout/day_workout_form_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late InMemoryWorkoutRepository repository;
  // 27/11/2026 é uma sexta-feira.
  final now = DateTime(2026, 11, 27, 15, 30);

  final supino = exercise('e1', 'Supino', MuscleGroup.peito, DateTime.monday);
  final triceps = exercise(
    'e2',
    'Tríceps',
    MuscleGroup.triceps,
    DateTime.monday,
  );

  setUp(() => repository = newRepository());

  DayWorkoutFormViewModel newForm() => DayWorkoutFormViewModel(
    repository,
    weekday: DateTime.monday,
    exercises: [supino, triceps],
    lastLogs: {
      'e1': log('old', 'e1', DateTime(2026, 11, 16), [(10, 60), (8, 62.5)]),
    },
    newId: sequentialIds(),
    clock: () => now,
  );

  test('data padrão é a última segunda até hoje', () {
    final vm = newForm();
    expect(vm.dayName, 'Segunda');
    expect(vm.date, DateTime(2026, 11, 23));
  });

  test('séries vêm do último treino; sem histórico, uma série vazia', () {
    final vm = newForm();
    final first = vm.entries.first;
    expect(first.prefilled, isTrue);
    expect(first.drafts.map((d) => '${d.reps}x${d.weight}'), [
      '10x60',
      '8x62,5',
    ]);
    final second = vm.entries.last;
    expect(second.prefilled, isFalse);
    expect(second.drafts.single.reps, '');
    expect(vm.includedCount, 2);
  });

  test('só aceita datas do mesmo dia da semana, até hoje', () {
    final vm = newForm();
    expect(vm.isSelectableDate(DateTime(2026, 11, 16)), isTrue);
    expect(vm.isSelectableDate(DateTime(2026, 11, 24)), isFalse); // terça
    expect(vm.isSelectableDate(DateTime(2026, 11, 30)), isFalse); // futuro

    vm.setDate(DateTime(2026, 11, 24));
    expect(vm.date, DateTime(2026, 11, 23), reason: 'data inválida ignorada');
    vm.setDate(DateTime(2026, 11, 16));
    expect(vm.date, DateTime(2026, 11, 16));
  });

  test('salva um treino por exercício marcado, todos na mesma data', () async {
    final vm = newForm();
    final key = vm.entries.last.drafts.single.key;
    vm
      ..updateReps('e2', key, '12')
      ..updateWeight('e2', key, '25')
      ..setNotes(' dia bom ');

    expect(vm.previewVolume, 10 * 60 + 8 * 62.5 + 12 * 25);
    expect(await vm.save(), isTrue);

    final logs = await repository.getLogs();
    expect(logs.map((l) => l.exerciseId).toSet(), {'e1', 'e2'});
    expect(logs.every((l) => l.date == DateTime(2026, 11, 23)), isTrue);
    expect(logs.every((l) => l.notes == 'dia bom'), isTrue);
    final tricepsLog = logs.firstWhere((l) => l.exerciseId == 'e2');
    expect(tricepsLog.maxWeight, 25);
  });

  test('exercício desmarcado não é salvo nem validado', () async {
    final vm = newForm();
    vm.setIncluded('e2', false); // tríceps com série vazia: ignorado
    expect(vm.includedCount, 1);
    expect(await vm.save(), isTrue);
    final logs = await repository.getLogs();
    expect(logs.single.exerciseId, 'e1');
  });

  test('sem nenhum exercício marcado não salva', () async {
    final vm = newForm()
      ..setIncluded('e1', false)
      ..setIncluded('e2', false);
    expect(await vm.save(), isFalse);
    expect(vm.error, 'Marque pelo menos um exercício feito.');
    expect(await repository.getLogs(), isEmpty);
  });

  test('série inválida mostra erro só no exercício marcado', () async {
    final vm = newForm();
    final key = vm.entries.last.drafts.single.key;
    expect(vm.repsError('e2', key), isNull, reason: 'antes de enviar');
    expect(await vm.save(), isFalse);
    expect(vm.error, 'Corrija as séries destacadas.');
    expect(vm.repsError('e2', key), 'Inválido');
    expect(await repository.getLogs(), isEmpty);
  });

  test('adicionar e remover séries por exercício', () {
    final vm = newForm();
    expect(vm.canRemoveSet('e2'), isFalse);
    vm.addSet('e2');
    expect(vm.entries.last.drafts, hasLength(2));
    vm.removeSet('e2', vm.entries.last.drafts.last.key);
    expect(vm.entries.last.drafts, hasLength(1));
  });
}
