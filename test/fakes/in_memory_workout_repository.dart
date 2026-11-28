import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/models/exercise.dart';
import 'package:diario_treinos/data/models/training_log.dart';
import 'package:diario_treinos/data/repositories/workout_repository.dart';

/// Repositório em memória para testes de ViewModel e de widget.
///
/// Imita as regras do servidor mock (nome duplicado → 409, exclusão em
/// cascata) e permite simular falha de rede com [failWith].
class InMemoryWorkoutRepository implements WorkoutRepository {
  final Map<String, Exercise> _exercises = {};
  final Map<String, TrainingLog> _logs = {};

  /// Quando definido, toda chamada lança este erro.
  Object? failWith;

  void _check() {
    if (failWith != null) throw failWith!;
  }

  @override
  Future<List<Exercise>> getExercises() async {
    _check();
    return _exercises.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<void> saveExercise(Exercise exercise) async {
    _check();
    final duplicate = _exercises.values.any(
      (e) =>
          e.id != exercise.id &&
          e.name.toLowerCase() == exercise.name.toLowerCase(),
    );
    if (duplicate) {
      throw const ApiException(
        'Já existe um exercício com esse nome.',
        statusCode: 409,
      );
    }
    _exercises[exercise.id] = exercise;
  }

  @override
  Future<void> deleteExercise(String exerciseId) async {
    _check();
    _exercises.remove(exerciseId);
    _logs.removeWhere((_, l) => l.exerciseId == exerciseId);
  }

  @override
  Future<List<TrainingLog>> getLogs({String? exerciseId}) async {
    _check();
    return _logs.values
        .where((l) => exerciseId == null || l.exerciseId == exerciseId)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  @override
  Future<void> saveLog(TrainingLog log) async {
    _check();
    _logs[log.id] = log;
  }

  @override
  Future<void> deleteLog(String logId) async {
    _check();
    _logs.remove(logId);
  }
}
