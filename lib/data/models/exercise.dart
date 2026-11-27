import 'muscle_group.dart';

/// Um exercício cadastrado no diário (ex.: "Supino reto").
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.createdAt,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
    id: json['id'] as String,
    name: json['name'] as String,
    muscleGroup: MuscleGroup.fromName(json['muscleGroup'] as String?),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  final String id;
  final String name;
  final MuscleGroup muscleGroup;
  final DateTime createdAt;

  Exercise copyWith({String? name, MuscleGroup? muscleGroup}) => Exercise(
    id: id,
    name: name ?? this.name,
    muscleGroup: muscleGroup ?? this.muscleGroup,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscleGroup': muscleGroup.name,
    'createdAt': createdAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Exercise &&
      other.id == id &&
      other.name == name &&
      other.muscleGroup == muscleGroup &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, muscleGroup, createdAt);
}
