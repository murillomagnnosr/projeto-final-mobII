export 'fakes/in_memory_workout_repository.dart';

import 'package:diario_treinos/data/models/exercise.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/data/models/training_log.dart';
import 'package:diario_treinos/data/models/workout_set.dart';

import 'fakes/in_memory_workout_repository.dart';

InMemoryWorkoutRepository newRepository() => InMemoryWorkoutRepository();

/// Gerador de ids previsível: id-1, id-2, ...
String Function() sequentialIds() {
  var next = 0;
  return () => 'id-${++next}';
}

Exercise exercise(
  String id,
  String name, [
  MuscleGroup group = MuscleGroup.peito,
]) => Exercise(
  id: id,
  name: name,
  muscleGroup: group,
  createdAt: DateTime(2026, 1, 1),
);

TrainingLog log(
  String id,
  String exerciseId,
  DateTime date,
  List<(int, double)> sets,
) => TrainingLog(
  id: id,
  exerciseId: exerciseId,
  date: date,
  sets: [for (final (r, w) in sets) WorkoutSet(reps: r, weightKg: w)],
);
