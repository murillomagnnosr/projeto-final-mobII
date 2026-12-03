import 'muscle_group.dart';

/// Um exercício cadastrado no diário (ex.: "Supino reto").
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.createdAt,
    this.weekday,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
    id: json['id'] as String,
    name: json['name'] as String,
    muscleGroup: MuscleGroup.fromName(json['muscleGroup'] as String?),
    createdAt: DateTime.parse(json['createdAt'] as String),
    weekday: (json['weekday'] as num?)?.toInt(),
  );

  final String id;
  final String name;
  final MuscleGroup muscleGroup;
  final DateTime createdAt;

  /// Dia da semana em que o exercício é treinado (1 = segunda … 5 = sexta,
  /// como [DateTime.monday]); `null` enquanto não foi distribuído.
  final int? weekday;

  Exercise copyWith({
    String? name,
    MuscleGroup? muscleGroup,
    int? weekday,
    bool clearWeekday = false,
  }) => Exercise(
    id: id,
    name: name ?? this.name,
    muscleGroup: muscleGroup ?? this.muscleGroup,
    createdAt: createdAt,
    weekday: clearWeekday ? null : (weekday ?? this.weekday),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscleGroup': muscleGroup.name,
    'createdAt': createdAt.toIso8601String(),
    'weekday': weekday,
  };

  @override
  bool operator ==(Object other) =>
      other is Exercise &&
      other.id == id &&
      other.name == name &&
      other.muscleGroup == muscleGroup &&
      other.createdAt == createdAt &&
      other.weekday == weekday;

  @override
  int get hashCode => Object.hash(id, name, muscleGroup, createdAt, weekday);
}
