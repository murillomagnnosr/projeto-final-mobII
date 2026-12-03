import 'dart:math' as math;

import '../../core/base_view_model.dart';
import '../../core/validators.dart';
import '../../core/weekdays.dart';
import '../../data/api/api_client.dart';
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
    } catch (e) {
      setError(describeError(e, 'Não foi possível carregar o histórico.'));
    } finally {
      setLoading(false);
    }
  }

  void selectMetric(ProgressMetric metric) {
    if (metric == _metric) return;
    _metric = metric;
    notifyListeners();
  }

  /// Remove o registro da tela na hora e depois no servidor. Se o servidor
  /// falhar, recarrega o histórico e devolve a mensagem de erro.
  Future<String?> deleteLog(String logId) async {
    _logs = _logs.where((l) => l.id != logId).toList();
    notifyListeners();
    try {
      await _repository.deleteLog(logId);
      return null;
    } catch (e) {
      await load();
      return describeError(e, 'Não foi possível excluir o treino.');
    }
  }

  /// Desfaz uma exclusão. Retorna o erro ou `null`.
  Future<String?> restoreLog(TrainingLog log) async {
    try {
      await _repository.saveLog(log);
    } catch (e) {
      return describeError(e, 'Não foi possível restaurar o treino.');
    }
    await load();
    return null;
  }

  /// Renomeia/reclassifica o exercício. Retorna o erro ou `null`.
  ///
  /// Nome vazio/longo é checado aqui; nome duplicado é recusado pelo
  /// servidor (409), cuja mensagem é repassada.
  Future<String?> updateExercise(
    String name,
    MuscleGroup group,
    int? weekday,
  ) async {
    final validation = validateExerciseName(name, const []);
    if (validation != null) return validation;
    final updated = isTrainingWeekday(weekday)
        ? _exercise.copyWith(
            name: name.trim(),
            muscleGroup: group,
            weekday: weekday,
          )
        : _exercise.copyWith(
            name: name.trim(),
            muscleGroup: group,
            clearWeekday: true,
          );
    try {
      await _repository.saveExercise(updated);
    } catch (e) {
      return describeError(e, 'Não foi possível salvar o exercício.');
    }
    _exercise = updated;
    notifyListeners();
    return null;
  }

  /// Exclui o exercício e o histórico. Retorna o erro ou `null`.
  Future<String?> deleteExercise() async {
    try {
      await _repository.deleteExercise(_exercise.id);
      return null;
    } catch (e) {
      return describeError(e, 'Não foi possível excluir o exercício.');
    }
  }
}
