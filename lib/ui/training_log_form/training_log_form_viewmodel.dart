import '../../core/base_view_model.dart';
import '../../core/formatters.dart';
import '../../core/types.dart';
import '../../data/api/api_client.dart';
import '../../data/models/training_log.dart';
import '../../data/models/workout_set.dart';
import '../../data/repositories/workout_repository.dart';

/// Rascunho editável de uma série (texto cru dos campos).
class SetDraft {
  SetDraft({required this.key, this.reps = '', this.weight = ''});

  /// Identificador estável para os widgets da linha.
  final int key;
  String reps;
  String weight;

  int? get parsedReps => int.tryParse(reps.trim());
  double? get parsedWeight => parseDecimal(weight);

  bool get isValid =>
      (parsedReps ?? 0) > 0 && parsedReps! <= 999 && _weightOk(parsedWeight);

  static bool _weightOk(double? w) => w != null && w >= 0 && w <= 1000;
}

/// ViewModel do formulário de registro/edição de treino.
class TrainingLogFormViewModel extends BaseViewModel {
  TrainingLogFormViewModel(
    this._repository, {
    required this.exerciseId,
    TrainingLog? initial,
    TrainingLog? lastLog,
    this._newId = uuidGenerator,
    Clock clock = systemClock,
  }) : _initial = initial,
       _today = dateOnly(clock()) {
    final source = initial ?? lastLog;
    prefilledFromLastLog = initial == null && lastLog != null;
    _date = initial?.date ?? _today;
    _notes = initial?.notes ?? '';
    if (source != null && source.sets.isNotEmpty) {
      for (final set in source.sets) {
        _drafts.add(
          SetDraft(
            key: _nextKey++,
            reps: '${set.reps}',
            weight: formatNumber(set.weightKg).replaceAll('.', ''),
          ),
        );
      }
    } else {
      _drafts.add(SetDraft(key: _nextKey++));
    }
  }

  static const int maxSets = 20;

  final WorkoutRepository _repository;
  final String exerciseId;
  final TrainingLog? _initial;
  final IdGenerator _newId;
  final DateTime _today;

  final List<SetDraft> _drafts = [];
  int _nextKey = 0;
  late DateTime _date;
  late String _notes;
  bool _submitted = false;

  /// `true` quando as séries vieram do último treino (novo registro).
  late final bool prefilledFromLastLog;

  bool get isEditing => _initial != null;
  DateTime get date => _date;
  DateTime get today => _today;
  String get notes => _notes;
  List<SetDraft> get sets => List.unmodifiable(_drafts);
  bool get canAddSet => _drafts.length < maxSets;
  bool get canRemoveSet => _drafts.length > 1;

  /// Volume calculado apenas com as séries válidas (prévia ao vivo).
  double get previewVolume => _drafts
      .where((d) => d.isValid)
      .fold(0, (sum, d) => sum + d.parsedReps! * d.parsedWeight!);

  void setDate(DateTime value) {
    _date = dateOnly(value);
    notifyListeners();
  }

  void setNotes(String value) => _notes = value;

  void addSet() {
    if (!canAddSet) return;
    final last = _drafts.isEmpty ? null : _drafts.last;
    _drafts.add(
      SetDraft(
        key: _nextKey++,
        reps: last?.reps ?? '',
        weight: last?.weight ?? '',
      ),
    );
    notifyListeners();
  }

  void removeSet(int key) {
    if (!canRemoveSet) return;
    _drafts.removeWhere((d) => d.key == key);
    notifyListeners();
  }

  void updateReps(int key, String value) {
    _draft(key).reps = value;
    notifyListeners();
  }

  void updateWeight(int key, String value) {
    _draft(key).weight = value;
    notifyListeners();
  }

  String? repsError(int key) {
    if (!_submitted) return null;
    final reps = _draft(key).parsedReps;
    if (reps == null || reps <= 0) return 'Inválido';
    if (reps > 999) return 'Máx. 999';
    return null;
  }

  String? weightError(int key) {
    if (!_submitted) return null;
    final weight = _draft(key).parsedWeight;
    if (weight == null || weight < 0) return 'Inválido';
    if (weight > 1000) return 'Máx. 1000';
    return null;
  }

  /// Valida e grava. Retorna `true` se o registro foi salvo.
  Future<bool> save() async {
    _submitted = true;
    if (_drafts.any((d) => !d.isValid)) {
      setError('Corrija as séries destacadas.');
      return false;
    }
    if (_date.isAfter(_today)) {
      setError('A data não pode estar no futuro.');
      return false;
    }
    setError(null);
    setLoading(true);
    try {
      final sets = [
        for (final d in _drafts)
          WorkoutSet(reps: d.parsedReps!, weightKg: d.parsedWeight!),
      ];
      await _repository.saveLog(
        TrainingLog(
          id: _initial?.id ?? _newId(),
          exerciseId: exerciseId,
          date: _date,
          sets: sets,
          notes: _notes.trim(),
        ),
      );
      return true;
    } catch (e) {
      setError(describeError(e, 'Não foi possível salvar o treino.'));
      return false;
    } finally {
      setLoading(false);
    }
  }

  SetDraft _draft(int key) => _drafts.firstWhere((d) => d.key == key);
}
