import '../api/api_client.dart';
import '../models/exercise.dart';
import '../models/training_log.dart';
import 'workout_repository.dart';

/// Repositório que consome a API REST do servidor (contrato em docs/api.md).
///
/// Os ids são gerados no app e enviados com `PUT /recurso/{id}`, que cria
/// ou atualiza; assim a mesma chamada serve para novo registro e edição.
class RemoteWorkoutRepository implements WorkoutRepository {
  RemoteWorkoutRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Exercise>> getExercises() async {
    final json = await _api.get('/exercises') as List<dynamic>;
    return json
        .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveExercise(Exercise exercise) =>
      _api.put('/exercises/${_id(exercise.id)}', exercise.toJson());

  @override
  Future<void> deleteExercise(String exerciseId) =>
      _api.delete('/exercises/${_id(exerciseId)}');

  @override
  Future<List<TrainingLog>> getLogs({String? exerciseId}) async {
    final json = await _api.get(
      '/logs',
      query: exerciseId == null ? null : {'exerciseId': exerciseId},
    ) as List<dynamic>;
    return json
        .map((l) => TrainingLog.fromJson(l as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveLog(TrainingLog log) =>
      _api.put('/logs/${_id(log.id)}', log.toJson());

  @override
  Future<void> deleteLog(String logId) => _api.delete('/logs/${_id(logId)}');

  static String _id(String id) => Uri.encodeComponent(id);
}
