import 'dart:convert';

import '../models/exercise.dart';
import '../models/training_log.dart';
import '../storage/key_value_storage.dart';
import 'workout_repository.dart';

/// Repositório que persiste os dados como JSON em um [KeyValueStorage].
class LocalWorkoutRepository implements WorkoutRepository {
  LocalWorkoutRepository(this._storage);

  static const exercisesKey = 'diario_treinos.exercises.v1';
  static const logsKey = 'diario_treinos.logs.v1';

  final KeyValueStorage _storage;

  @override
  Future<List<Exercise>> getExercises() async {
    final exercises = _readList(exercisesKey, Exercise.fromJson);
    exercises.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return exercises;
  }

  @override
  Future<void> saveExercise(Exercise exercise) async {
    final exercises = _readList(exercisesKey, Exercise.fromJson);
    final index = exercises.indexWhere((e) => e.id == exercise.id);
    if (index >= 0) {
      exercises[index] = exercise;
    } else {
      exercises.add(exercise);
    }
    await _writeList(exercisesKey, exercises.map((e) => e.toJson()));
  }

  @override
  Future<void> deleteExercise(String exerciseId) async {
    final exercises = _readList(exercisesKey, Exercise.fromJson)
      ..removeWhere((e) => e.id == exerciseId);
    final logs = _readList(logsKey, TrainingLog.fromJson)
      ..removeWhere((l) => l.exerciseId == exerciseId);
    await _writeList(exercisesKey, exercises.map((e) => e.toJson()));
    await _writeList(logsKey, logs.map((l) => l.toJson()));
  }

  @override
  Future<List<TrainingLog>> getLogs({String? exerciseId}) async {
    final logs = _readList(logsKey, TrainingLog.fromJson);
    final filtered = exerciseId == null
        ? logs
        : logs.where((l) => l.exerciseId == exerciseId).toList();
    filtered.sort((a, b) => a.date.compareTo(b.date));
    return filtered;
  }

  @override
  Future<void> saveLog(TrainingLog log) async {
    final logs = _readList(logsKey, TrainingLog.fromJson);
    final index = logs.indexWhere((l) => l.id == log.id);
    if (index >= 0) {
      logs[index] = log;
    } else {
      logs.add(log);
    }
    await _writeList(logsKey, logs.map((l) => l.toJson()));
  }

  @override
  Future<void> deleteLog(String logId) async {
    final logs = _readList(logsKey, TrainingLog.fromJson)
      ..removeWhere((l) => l.id == logId);
    await _writeList(logsKey, logs.map((l) => l.toJson()));
  }

  List<T> _readList<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final raw = _storage.read(key);
    if (raw == null || raw.isEmpty) return <T>[];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeList(String key, Iterable<Map<String, dynamic>> items) =>
      _storage.write(key, jsonEncode(items.toList()));
}
