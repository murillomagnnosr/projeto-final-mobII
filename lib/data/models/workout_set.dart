/// Uma série executada: número de repetições com uma carga.
class WorkoutSet {
  const WorkoutSet({required this.reps, required this.weightKg});

  factory WorkoutSet.fromJson(Map<String, dynamic> json) => WorkoutSet(
    reps: (json['reps'] as num).toInt(),
    weightKg: (json['weightKg'] as num).toDouble(),
  );

  final int reps;
  final double weightKg;

  /// Volume da série (repetições × carga).
  double get volume => reps * weightKg;

  /// Carga máxima estimada para 1 repetição (fórmula de Epley).
  double get estimatedOneRepMax =>
      reps <= 1 ? weightKg : weightKg * (1 + reps / 30);

  Map<String, dynamic> toJson() => {'reps': reps, 'weightKg': weightKg};

  @override
  bool operator ==(Object other) =>
      other is WorkoutSet && other.reps == reps && other.weightKg == weightKg;

  @override
  int get hashCode => Object.hash(reps, weightKg);
}
