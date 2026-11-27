import '../models/exercise.dart';
import '../models/training_log.dart';

/// Contrato de acesso aos dados do diário de treinos.
///
/// Os ViewModels dependem apenas desta interface.
abstract interface class WorkoutRepository {
  /// Exercícios ordenados por nome.
  Future<List<Exercise>> getExercises();

  /// Cria ou atualiza um exercício (pelo `id`).
  Future<void> saveExercise(Exercise exercise);

  /// Remove o exercício e todos os seus registros de treino.
  Future<void> deleteExercise(String exerciseId);

  /// Registros ordenados por data crescente; filtra por exercício se informado.
  Future<List<TrainingLog>> getLogs({String? exerciseId});

  /// Cria ou atualiza um registro de treino (pelo `id`).
  Future<void> saveLog(TrainingLog log);

  /// Remove um registro de treino.
  Future<void> deleteLog(String logId);
}
