import 'dart:math' as math;

import '../../core/base_view_model.dart';
import '../../core/types.dart';
import '../../core/validators.dart';
import '../../core/weekdays.dart';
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

/// Situação de um dia de treino na semana atual.
enum DayStatus {
  /// Já registrado nesta semana.
  done,

  /// É hoje e ainda não foi registrado.
  today,

  /// O dia já passou nesta semana e não foi registrado.
  pending,

  /// Ainda vai chegar nesta semana.
  upcoming,

  /// Sem exercícios (descanso).
  rest,
}

/// Exercícios de um dia da semana: a "combinação" de treino daquele dia.
class DayPlan {
  const DayPlan({
    required this.weekday,
    required this.summaries,
    required this.isToday,
    this.status = DayStatus.upcoming,
  });

  /// 1 = segunda … 5 = sexta.
  final int weekday;
  final List<ExerciseSummary> summaries;
  final bool isToday;

  /// Se o treino do dia já foi feito nesta semana (ver [DayStatus]).
  final DayStatus status;

  String get name => weekdayName(weekday);
  bool get isEmpty => summaries.isEmpty;
  List<Exercise> get exercises => [for (final s in summaries) s.exercise];

  /// Grupos musculares do dia, sem repetir: "Peito + Tríceps".
  String get combination {
    final groups = <MuscleGroup>{
      for (final s in summaries) s.exercise.muscleGroup,
    };
    return MuscleGroup.values
        .where(groups.contains)
        .map((g) => g.label)
        .join(' + ');
  }

  /// Data do último treino registrado em algum exercício do dia.
  DateTime? get lastSession {
    DateTime? latest;
    for (final s in summaries) {
      final date = s.lastLog?.date;
      if (date != null && (latest == null || date.isAfter(latest))) {
        latest = date;
      }
    }
    return latest;
  }

  /// Último treino de cada exercício (para pré-preencher o registro do dia).
  Map<String, TrainingLog> get lastLogs => {
    for (final s in summaries)
      if (s.lastLog != null) s.exercise.id: s.lastLog!,
  };
}

/// Quão justa está a distribuição dos exercícios entre os dias.
class WeekBalance {
  const WeekBalance(this.counts);

  /// Exercícios por dia de treino (segunda a sexta).
  final Map<int, int> counts;

  int get total => counts.values.fold(0, (a, b) => a + b);
  int get busiestCount => counts.values.reduce(math.max);
  int get lightestCount => counts.values.reduce(math.min);

  /// Média de exercícios por dia de treino.
  double get average => total / counts.length;

  /// Diferença aceita entre o dia mais cheio e o mais vazio: metade da
  /// média, no mínimo 1. Ex.: média 7,6 → até 4; média 2 → até 1.
  int get tolerance => math.max(1, (average / 2).round());

  /// Justa quando a diferença entre o dia mais cheio e o mais vazio cabe na
  /// [tolerance] — proporcional ao tamanho dos treinos, para uma divisão
  /// como 7/8/9/6/8 ser justa, mas um dia vazio no meio de dias cheios não.
  bool get isBalanced => busiestCount - lightestCount <= tolerance;

  int get busiestDay =>
      trainingWeekdays.firstWhere((d) => counts[d] == busiestCount);
  int get lightestDay =>
      trainingWeekdays.firstWhere((d) => counts[d] == lightestCount);

  /// Dica para equilibrar (null quando já está justa).
  String? get suggestion => isBalanced
      ? null
      : 'Mova um exercício de ${weekdayName(busiestDay)} '
            '($busiestCount) para ${weekdayName(lightestDay)} '
            '($lightestCount).';
}

/// ViewModel da aba Treinos: a semana de treino (segunda a sexta), o
/// equilíbrio da distribuição e o cadastro/movimentação de exercícios.
/// Compartilhado com as abas Recordes e Perfil.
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
  bool _loadedOnce = false;

  List<ExerciseSummary> get summaries => _summaries;
  DateTime get today => dateOnly(_clock());

  int get totalLogs => _summaries.fold(0, (sum, s) => sum + s.logCount);

  bool get isEmpty => _loadedOnce && _summaries.isEmpty && error == null;

  /// Segunda a sexta, cada dia com seus exercícios.
  List<DayPlan> get week => [for (final d in trainingWeekdays) dayPlan(d)];

  DayPlan dayPlan(int weekday) {
    // Ordem do treino = ordem de cadastro (novos exercícios vão para o fim).
    final summaries =
        _summaries.where((s) => s.exercise.weekday == weekday).toList()..sort(
          (a, b) => a.exercise.createdAt.compareTo(b.exercise.createdAt),
        );
    final draft = DayPlan(
      weekday: weekday,
      summaries: summaries,
      isToday: today.weekday == weekday,
    );
    return DayPlan(
      weekday: weekday,
      summaries: summaries,
      isToday: draft.isToday,
      status: _statusOf(draft),
    );
  }

  /// Segunda-feira da semana atual.
  DateTime get weekStart =>
      today.subtract(Duration(days: today.weekday - DateTime.monday));

  /// Plano de hoje; no fim de semana, o do próximo dia de treino (segunda).
  DayPlan get nextPlan => dayPlan(
    isTrainingWeekday(today.weekday) ? today.weekday : DateTime.monday,
  );

  /// Dias de treino (com exercícios) já feitos nesta semana / total.
  int get doneThisWeek => week.where((d) => d.status == DayStatus.done).length;
  int get trainingDays => week.where((d) => !d.isEmpty).length;

  DayStatus _statusOf(DayPlan plan) {
    if (plan.isEmpty) return DayStatus.rest;
    final last = plan.lastSession;
    if (last != null && !last.isBefore(weekStart)) return DayStatus.done;
    if (plan.weekday == today.weekday) return DayStatus.today;
    return plan.weekday < today.weekday
        ? DayStatus.pending
        : DayStatus.upcoming;
  }

  /// Exercícios ainda sem dia (precisam ser distribuídos para registrar).
  List<ExerciseSummary> get unassigned =>
      _summaries.where((s) => !isTrainingWeekday(s.exercise.weekday)).toList();

  WeekBalance get balance => WeekBalance({
    for (final d in trainingWeekdays)
      d: _summaries.where((s) => s.exercise.weekday == d).length,
  });

  /// Dia com menos exercícios: sugerido ao cadastrar, para manter a
  /// distribuição justa.
  int get suggestedWeekday => balance.lightestDay;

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
      _loadedOnce = true;
      setError(null);
    } catch (e) {
      setError(describeError(e, 'Não foi possível carregar os exercícios.'));
    } finally {
      setLoading(false);
    }
  }

  /// Cadastra um exercício no [weekday] escolhido (ou sem dia).
  /// Retorna a mensagem de erro ou `null` se deu certo.
  Future<String?> addExercise(
    String name,
    MuscleGroup group, {
    int? weekday,
  }) async {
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
          weekday: isTrainingWeekday(weekday) ? weekday : null,
        ),
      );
    } catch (e) {
      return describeError(e, 'Não foi possível salvar o exercício.');
    }
    await load();
    return null;
  }

  /// Muda o dia do exercício (distribuição manual). `null` tira do plano.
  /// Retorna a mensagem de erro ou `null` se deu certo.
  Future<String?> moveExercise(String exerciseId, int? weekday) async {
    final matches = _summaries.where((s) => s.exercise.id == exerciseId);
    if (matches.isEmpty) return 'Exercício não encontrado.';
    final exercise = matches.first.exercise;
    final updated = isTrainingWeekday(weekday)
        ? exercise.copyWith(weekday: weekday)
        : exercise.copyWith(clearWeekday: true);
    try {
      await _repository.saveExercise(updated);
    } catch (e) {
      return describeError(e, 'Não foi possível mudar o dia.');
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
