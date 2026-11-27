/// Grupo muscular principal trabalhado por um exercício.
enum MuscleGroup {
  peito('Peito'),
  costas('Costas'),
  pernas('Pernas'),
  ombros('Ombros'),
  biceps('Bíceps'),
  triceps('Tríceps'),
  abdomen('Abdômen'),
  outro('Outro');

  const MuscleGroup(this.label);

  /// Nome exibido na interface.
  final String label;

  /// Converte o nome salvo em JSON; valores desconhecidos viram [outro].
  static MuscleGroup fromName(String? name) => MuscleGroup.values.firstWhere(
    (group) => group.name == name,
    orElse: () => MuscleGroup.outro,
  );
}
