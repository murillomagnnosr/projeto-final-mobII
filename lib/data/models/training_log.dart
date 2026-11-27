import 'dart:math' as math;

import 'workout_set.dart';

/// Registro de um treino de um exercício em um dia: lista de séries e cargas.
class TrainingLog {
  TrainingLog({
    required this.id,
    required this.exerciseId,
    required this.date,
    required List<WorkoutSet> sets,
    this.notes = '',
  }) : sets = List.unmodifiable(sets);

  factory TrainingLog.fromJson(Map<String, dynamic> json) => TrainingLog(
    id: json['id'] as String,
    exerciseId: json['exerciseId'] as String,
    date: DateTime.parse(json['date'] as String),
    sets: (json['sets'] as List<dynamic>)
        .map((s) => WorkoutSet.fromJson(s as Map<String, dynamic>))
        .toList(),
    notes: json['notes'] as String? ?? '',
  );

  final String id;
  final String exerciseId;
  final DateTime date;
  final List<WorkoutSet> sets;
  final String notes;

  /// Maior carga usada no treino.
  double get maxWeight =>
      sets.isEmpty ? 0 : sets.map((s) => s.weightKg).reduce(math.max);

  /// Soma do volume (reps × carga) de todas as séries.
  double get totalVolume => sets.fold(0, (sum, s) => sum + s.volume);

  /// Total de repetições do treino.
  int get totalReps => sets.fold(0, (sum, s) => sum + s.reps);

  /// Melhor 1RM estimado entre as séries.
  double get bestEstimatedOneRepMax =>
      sets.isEmpty ? 0 : sets.map((s) => s.estimatedOneRepMax).reduce(math.max);

  TrainingLog copyWith({
    DateTime? date,
    List<WorkoutSet>? sets,
    String? notes,
  }) => TrainingLog(
    id: id,
    exerciseId: exerciseId,
    date: date ?? this.date,
    sets: sets ?? this.sets,
    notes: notes ?? this.notes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'exerciseId': exerciseId,
    'date': date.toIso8601String(),
    'sets': sets.map((s) => s.toJson()).toList(),
    'notes': notes,
  };
}
