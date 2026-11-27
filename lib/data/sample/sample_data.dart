import '../models/exercise.dart';
import '../models/muscle_group.dart';
import '../models/training_log.dart';
import '../models/workout_set.dart';
import '../repositories/workout_repository.dart';

/// Gera um histórico de exemplo (10 semanas) para demonstrar os gráficos.
abstract final class SampleData {
  static const weeks = 10;

  static Future<void> populate(
    WorkoutRepository repository, {
    required String Function() newId,
    required DateTime now,
  }) async {
    final today = DateTime(now.year, now.month, now.day);
    const specs = [
      ('Supino reto', MuscleGroup.peito, 40.0, 2.5, 10),
      ('Agachamento livre', MuscleGroup.pernas, 60.0, 5.0, 8),
      ('Remada curvada', MuscleGroup.costas, 35.0, 2.5, 10),
      ('Desenvolvimento com halteres', MuscleGroup.ombros, 12.0, 1.0, 12),
      ('Rosca direta', MuscleGroup.biceps, 10.0, 1.0, 12),
    ];

    for (var i = 0; i < specs.length; i++) {
      final (name, group, start, step, reps) = specs[i];
      final exercise = Exercise(
        id: newId(),
        name: name,
        muscleGroup: group,
        createdAt: today.subtract(const Duration(days: weeks * 7)),
      );
      await repository.saveExercise(exercise);

      for (var week = 0; week < weeks; week++) {
        // Progressão linear com uma semana de "deload" no meio do ciclo.
        final progress = week >= 6 ? week - 1 : week;
        final weight = start + step * progress;
        await repository.saveLog(
          TrainingLog(
            id: newId(),
            exerciseId: exercise.id,
            date: today.subtract(Duration(days: (weeks - 1 - week) * 7 + i)),
            sets: [
              WorkoutSet(reps: reps, weightKg: weight),
              WorkoutSet(reps: reps, weightKg: weight),
              WorkoutSet(reps: reps - 2, weightKg: weight + step),
            ],
            notes: week == 6 ? 'Semana de deload.' : '',
          ),
        );
      }
    }
  }
}
