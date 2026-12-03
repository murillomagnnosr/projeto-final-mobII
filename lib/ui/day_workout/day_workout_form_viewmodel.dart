import '../../core/base_view_model.dart';
import '../../core/formatters.dart';
import '../../core/types.dart';
import '../../core/weekdays.dart';
import '../../data/api/api_client.dart';
import '../../data/models/exercise.dart';
import '../../data/models/training_log.dart';
import '../../data/models/workout_set.dart';
import '../../data/repositories/workout_repository.dart';
import '../training_log_form/training_log_form_viewmodel.dart' show SetDraft;

/// Um exercício dentro do registro do dia: se foi feito e suas séries.
class DayExerciseEntry {
  DayExerciseEntry({
    required this.exercise,
    required this.drafts,
    required this.prefilled,
  });

  final Exercise exercise;
  final List<SetDraft> drafts;

  /// As séries vieram do último treino desse exercício.
  final bool prefilled;

  /// Desmarcado = o exercício não foi feito hoje e não é salvo.
  bool included = true;

  bool get isValid => drafts.every((d) => d.isValid);

  double get volume => drafts
      .where((d) => d.isValid)
      .fold(0, (sum, d) => sum + d.parsedReps! * d.parsedWeight!);
}

/// ViewModel do registro por dia da semana: todos os exercícios do dia num
/// formulário só. Ao salvar, cada exercício feito vira um `TrainingLog` com
/// a mesma data — assim cada um continua com seu gráfico de evolução.
class DayWorkoutFormViewModel extends BaseViewModel {
  DayWorkoutFormViewModel(
    this._repository, {
    required this.weekday,
    required List<Exercise> exercises,
    Map<String, TrainingLog> lastLogs = const {},
    this._newId = uuidGenerator,
    Clock clock = systemClock,
  }) : _today = dateOnly(clock()) {
    _date = lastOccurrenceOf(weekday, _today);
    for (final exercise in exercises) {
      final last = lastLogs[exercise.id];
      final drafts = <SetDraft>[
        if (last != null)
          for (final set in last.sets)
            SetDraft(
              key: _nextKey++,
              reps: '${set.reps}',
              weight: formatNumber(set.weightKg).replaceAll('.', ''),
            )
        else
          SetDraft(key: _nextKey++),
      ];
      _entries.add(
        DayExerciseEntry(
          exercise: exercise,
          drafts: drafts,
          prefilled: last != null,
        ),
      );
    }
  }

  static const int maxSets = 20;

  final WorkoutRepository _repository;
  final IdGenerator _newId;
  final DateTime _today;

  /// 1 = segunda … 5 = sexta.
  final int weekday;

  final List<DayExerciseEntry> _entries = [];
  int _nextKey = 0;
  late DateTime _date;
  String _notes = '';
  bool _submitted = false;

  List<DayExerciseEntry> get entries => List.unmodifiable(_entries);
  String get dayName => weekdayName(weekday);
  DateTime get date => _date;
  DateTime get today => _today;
  String get notes => _notes;
  bool get hasExercises => _entries.isNotEmpty;
  int get includedCount => _entries.where((e) => e.included).length;

  /// Volume total dos exercícios marcados (prévia ao vivo).
  double get previewVolume =>
      _entries.where((e) => e.included).fold(0, (sum, e) => sum + e.volume);

  /// Só datas do mesmo dia da semana, até hoje.
  bool isSelectableDate(DateTime day) =>
      day.weekday == weekday && !dateOnly(day).isAfter(_today);

  void setDate(DateTime value) {
    if (!isSelectableDate(value)) return;
    _date = dateOnly(value);
    notifyListeners();
  }

  void setNotes(String value) => _notes = value;

  void setIncluded(String exerciseId, bool included) {
    _entry(exerciseId).included = included;
    if (error != null) setError(null);
    notifyListeners();
  }

  bool canRemoveSet(String exerciseId) => _entry(exerciseId).drafts.length > 1;

  void addSet(String exerciseId) {
    final drafts = _entry(exerciseId).drafts;
    if (drafts.length >= maxSets) return;
    final last = drafts.last;
    drafts.add(SetDraft(key: _nextKey++, reps: last.reps, weight: last.weight));
    notifyListeners();
  }

  void removeSet(String exerciseId, int key) {
    if (!canRemoveSet(exerciseId)) return;
    _entry(exerciseId).drafts.removeWhere((d) => d.key == key);
    notifyListeners();
  }

  void updateReps(String exerciseId, int key, String value) {
    _draft(exerciseId, key).reps = value;
    notifyListeners();
  }

  void updateWeight(String exerciseId, int key, String value) {
    _draft(exerciseId, key).weight = value;
    notifyListeners();
  }

  String? repsError(String exerciseId, int key) {
    if (!_submitted || !_entry(exerciseId).included) return null;
    final reps = _draft(exerciseId, key).parsedReps;
    if (reps == null || reps <= 0) return 'Inválido';
    if (reps > 999) return 'Máx. 999';
    return null;
  }

  String? weightError(String exerciseId, int key) {
    if (!_submitted || !_entry(exerciseId).included) return null;
    final weight = _draft(exerciseId, key).parsedWeight;
    if (weight == null || weight < 0) return 'Inválido';
    if (weight > 1000) return 'Máx. 1000';
    return null;
  }

  /// Valida e grava um treino por exercício marcado.
  /// Retorna `true` se tudo foi salvo.
  Future<bool> save() async {
    if (isLoading) return false;
    _submitted = true;
    final included = _entries.where((e) => e.included).toList();
    if (included.isEmpty) {
      setError('Marque pelo menos um exercício feito.');
      return false;
    }
    if (included.any((e) => !e.isValid)) {
      setError('Corrija as séries destacadas.');
      return false;
    }
    if (!isSelectableDate(_date)) {
      setError('Escolha uma $dayName até hoje.');
      return false;
    }
    setError(null);
    setLoading(true);
    var saved = 0;
    try {
      for (final entry in included) {
        await _repository.saveLog(
          TrainingLog(
            id: _newId(),
            exerciseId: entry.exercise.id,
            date: _date,
            sets: [
              for (final d in entry.drafts)
                WorkoutSet(reps: d.parsedReps!, weightKg: d.parsedWeight!),
            ],
            notes: _notes.trim(),
          ),
        );
        saved++;
      }
      return true;
    } catch (e) {
      final reason = describeError(e, 'Não foi possível salvar o treino.');
      setError(
        saved == 0
            ? reason
            : '$reason ($saved de ${included.length} exercícios salvos).',
      );
      return false;
    } finally {
      setLoading(false);
    }
  }

  DayExerciseEntry _entry(String exerciseId) =>
      _entries.firstWhere((e) => e.exercise.id == exerciseId);

  SetDraft _draft(String exerciseId, int key) =>
      _entry(exerciseId).drafts.firstWhere((d) => d.key == key);
}
