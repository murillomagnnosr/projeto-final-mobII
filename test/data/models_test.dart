import 'package:diario_treinos/data/models/exercise.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/data/models/progress_metric.dart';
import 'package:diario_treinos/data/models/training_log.dart';
import 'package:diario_treinos/data/models/workout_set.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  group('WorkoutSet', () {
    test('calcula volume e 1RM estimado (Epley)', () {
      const set = WorkoutSet(reps: 10, weightKg: 60);
      expect(set.volume, 600);
      expect(set.estimatedOneRepMax, closeTo(80, 0.001));
      expect(const WorkoutSet(reps: 1, weightKg: 100).estimatedOneRepMax, 100);
    });
  });

  group('TrainingLog', () {
    final training = log('l1', 'e1', DateTime(2026, 3, 1), [
      (10, 60),
      (8, 70),
      (6, 72.5),
    ]);

    test('agrega carga máxima, volume e repetições', () {
      expect(training.maxWeight, 72.5);
      expect(training.totalVolume, 600 + 560 + 435);
      expect(training.totalReps, 24);
    });

    test('serializa e desserializa sem perder dados', () {
      final copy = TrainingLog.fromJson(training.toJson());
      expect(copy.id, training.id);
      expect(copy.exerciseId, training.exerciseId);
      expect(copy.date, training.date);
      expect(copy.sets, training.sets);
    });

    test('sem séries, métricas são zero', () {
      final empty = log('l2', 'e1', DateTime(2026), []);
      expect(empty.maxWeight, 0);
      expect(empty.bestEstimatedOneRepMax, 0);
    });
  });

  group('Exercise', () {
    test('round-trip JSON e grupo desconhecido vira "outro"', () {
      final original = exercise('e1', 'Supino', MuscleGroup.peito);
      expect(Exercise.fromJson(original.toJson()), original);
      final json = original.toJson()..['muscleGroup'] = 'inexistente';
      expect(Exercise.fromJson(json).muscleGroup, MuscleGroup.outro);
    });
  });

  test('ProgressMetric extrai o valor certo de cada treino', () {
    final training = log('l1', 'e1', DateTime(2026), [(10, 50), (5, 60)]);
    expect(ProgressMetric.maxWeight.valueOf(training), 60);
    expect(ProgressMetric.volume.valueOf(training), 800);
    expect(ProgressMetric.reps.valueOf(training), 15);
    expect(ProgressMetric.oneRepMax.valueOf(training), closeTo(70, 0.001));
  });
}
