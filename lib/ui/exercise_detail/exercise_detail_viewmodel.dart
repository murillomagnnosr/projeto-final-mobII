import 'dart:math' as math;

import '../../core/base_view_model.dart';
import '../../core/validators.dart';
import '../../data/models/exercise.dart';
import '../../data/models/muscle_group.dart';
import '../../data/models/progress_metric.dart';
import '../../data/models/training_log.dart';
import '../../data/repositories/workout_repository.dart';

/// ViewModel da tela de um exercício: histórico, estatísticas e gráfico.
class ExerciseDetailViewModel extends BaseViewModel {
  ExerciseDetailViewModel(this._repository, Exercise exercise)
    : _exercise = exercise;

  final WorkoutRepository _repository;
  Exercise _exercise;

  /// Registros em ordem cronológica crescente.
  List<TrainingLog> _logs = const [];
  ProgressMetric _metric = ProgressMetric.maxWeight;

  Exercise get exercise => _exercise;
  ProgressMetric get metric => _metric;
  int get sessionCount => _logs.length;
  bool get hasLogs => _logs.isNotEmpty;

  /// Histórico do mais recente para o mais antigo.
  List<TrainingLog> get history => _logs.reversed.toList();

  /// Último treino (usado para pré-preencher um novo registro).
  TrainingLog? get lastLog => _logs.isEmpty ? null : _logs.last;

  /// Pontos do gráfico para a métrica selecionada.
  List<ProgressPoint> get points => [
    for (final log in _logs) ProgressPoint(log.date, _metric.valueOf(log)),
  ];

  /// Maior carga já registrada (recorde pessoal).
  double? get personalRecord =>
      _logs.isEmpty ? null : _logs.map((l) => l.maxWeight).reduce(math.max);

  /// Id do treino em que o recorde foi batido pela primeira vez.
  String? get personalRecordLogId {
    final record = personalRecord;
    if (record == null) return null;
    return _logs.firstWhere((l) => l.maxWeight == record).id;
  }

  /// Variação percentual da métrica selecionada do primeiro ao último treino.
  double? get progressPercent {
    if (_logs.length < 2) return null;
    final first = _metric.valueOf(_logs.first);
    final last = _metric.valueOf(_logs.last);
    if (first == 0) return null;
    return (last - first) / first * 100;
  }

  Future<void> load() async {
    setLoading(true);
    try {
      _logs = await _repository.getLogs(exerciseId: _exercise.id);
      setError(null);
    } catch (_) {
      setError('Não foi possível carregar o histórico.');
    } finally {
      setLoading(false);
    }
  }

  void selectMetric(ProgressMetric metric) {
    if (metric == _metric) return;
    _metric = metric;
    notifyListeners();
  }

  /// Remove o registro imediatamente da tela e depois do armazenamento.
  Future<void> deleteLog(String logId) async {
    _logs = _logs.where((l) => l.id != logId).toList();
    notifyListeners();
    await _repository.deleteLog(logId);
  }

  /// Desfaz uma exclusão.
  Future<void> restoreLog(TrainingLog log) async {
    await _repository.saveLog(log);
    await load();
  }

  /// Renomeia/reclassifica o exercício. Retorna o erro ou `null`.
  Future<String?> updateExercise(String name, MuscleGroup group) async {
    final existing = await _repository.getExercises();
    final validation = validateExerciseName(
      name,
      existing,
      ignoreId: _exercise.id,
    );
    if (validation != null) return validation;
    final updated = _exercise.copyWith(name: name.trim(), muscleGroup: group);
    await _repository.saveExercise(updated);
    _exercise = updated;
    notifyListeners();
    return null;
  }

  Future<void> deleteExercise() => _repository.deleteExercise(_exercise.id);
}
