import 'dart:math' as math;

import '../../core/base_view_model.dart';
import '../../core/types.dart';
import '../../core/validators.dart';
import '../../data/api/api_client.dart';
import '../../data/models/exercise.dart';
import '../../data/models/muscle_group.dart';
import '../../data/models/training_log.dart';
import '../../data/repositories/workout_repository.dart';

/// Dados de um exercício já prontos para a lista.
class ExerciseSummary {
  const ExerciseSummary({
    required this.exercise,
    required this.logCount,
    this.firstLog,
    this.lastLog,
    this.previousLog,
    this.personalRecord,
  });

  final Exercise exercise;
  final int logCount;
  final TrainingLog? firstLog;
  final TrainingLog? lastLog;
  final TrainingLog? previousLog;

  /// Maior carga já registrada no exercício.
  final double? personalRecord;

  /// Variação da carga máxima entre o último treino e o anterior.
  double? get lastChange => lastLog != null && previousLog != null
      ? lastLog!.maxWeight - previousLog!.maxWeight
      : null;

  /// Evolução percentual da carga máxima, do primeiro ao último treino.
  double? get progressPercent {
    if (logCount < 2 || firstLog == null || lastLog == null) return null;
    final first = firstLog!.maxWeight;
    if (first == 0) return null;
    return (lastLog!.maxWeight - first) / first * 100;
  }
}

/// ViewModel da tela inicial: lista de exercícios.
class ExerciseListViewModel extends BaseViewModel {
  ExerciseListViewModel(
    this._repository, {
    this._newId = uuidGenerator,
    this._clock = systemClock,
  });

  final WorkoutRepository _repository;
  final IdGenerator _newId;
  final Clock _clock;

  List<ExerciseSummary> _summaries = const [];
  MuscleGroup? _filter;
  bool _loadedOnce = false;

  List<ExerciseSummary> get summaries => _summaries;
  MuscleGroup? get filter => _filter;

  /// Exercícios visíveis segundo o filtro de grupo muscular.
  List<ExerciseSummary> get visibleSummaries => _filter == null
      ? _summaries
      : _summaries.where((s) => s.exercise.muscleGroup == _filter).toList();

  /// Grupos musculares presentes na lista (para os chips de filtro).
  List<MuscleGroup> get availableGroups {
    final groups = _summaries.map((s) => s.exercise.muscleGroup).toSet();
    return MuscleGroup.values.where(groups.contains).toList();
  }

  int get totalLogs => _summaries.fold(0, (sum, s) => sum + s.logCount);

  /// Exercícios com treino, do que mais evoluiu para o que menos evoluiu
  /// (quem tem só um treino, sem evolução calculável, fica no fim).
  List<ExerciseSummary> get progressRanking {
    final withLogs = _summaries.where((s) => s.logCount > 0).toList();
    withLogs.sort((a, b) {
      final pa = a.progressPercent;
      final pb = b.progressPercent;
      if (pa == null && pb == null) return 0;
      if (pa == null) return 1;
      if (pb == null) return -1;
      return pb.compareTo(pa);
    });
    return withLogs;
  }

  /// Grupo muscular com mais treinos registrados (null se não há treinos).
  MuscleGroup? get mostTrainedGroup {
    final count = <MuscleGroup, int>{};
    for (final s in _summaries) {
      if (s.logCount == 0) continue;
      count.update(
        s.exercise.muscleGroup,
        (n) => n + s.logCount,
        ifAbsent: () => s.logCount,
      );
    }
    if (count.isEmpty) return null;
    return count.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  bool get isEmpty => _loadedOnce && _summaries.isEmpty && error == null;

  Future<void> load() async {
    setLoading(true);
    try {
      final exercises = await _repository.getExercises();
      final logs = await _repository.getLogs();
      final byExercise = <String, List<TrainingLog>>{};
      for (final log in logs) {
        byExercise.putIfAbsent(log.exerciseId, () => []).add(log);
      }
      _summaries = [
        for (final exercise in exercises)
          _summarize(exercise, byExercise[exercise.id] ?? const []),
      ];
      if (_filter != null && !availableGroups.contains(_filter)) {
        _filter = null;
      }
      _loadedOnce = true;
      setError(null);
    } catch (e) {
      setError(describeError(e, 'Não foi possível carregar os exercícios.'));
    } finally {
      setLoading(false);
    }
  }

  void selectFilter(MuscleGroup? group) {
    _filter = group;
    notifyListeners();
  }

  /// Cadastra um exercício. Retorna a mensagem de erro ou `null` se deu certo.
  Future<String?> addExercise(String name, MuscleGroup group) async {
    final validation = validateExerciseName(
      name,
      _summaries.map((s) => s.exercise),
    );
    if (validation != null) return validation;
    try {
      await _repository.saveExercise(
        Exercise(
          id: _newId(),
          name: name.trim(),
          muscleGroup: group,
          createdAt: _clock(),
        ),
      );
    } catch (e) {
      return describeError(e, 'Não foi possível salvar o exercício.');
    }
    await load();
    return null;
  }

  /// Exclui o exercício. Retorna a mensagem de erro ou `null` se deu certo.
  Future<String?> deleteExercise(String exerciseId) async {
    try {
      await _repository.deleteExercise(exerciseId);
    } catch (e) {
      return describeError(e, 'Não foi possível excluir o exercício.');
    }
    await load();
    return null;
  }

  ExerciseSummary _summarize(Exercise exercise, List<TrainingLog> logs) =>
      ExerciseSummary(
        exercise: exercise,
        logCount: logs.length,
        firstLog: logs.isEmpty ? null : logs.first,
        lastLog: logs.isEmpty ? null : logs.last,
        previousLog: logs.length < 2 ? null : logs[logs.length - 2],
        personalRecord: logs.isEmpty
            ? null
            : logs.map((l) => l.maxWeight).reduce(math.max),
      );
}
