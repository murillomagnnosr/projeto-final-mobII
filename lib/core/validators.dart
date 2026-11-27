import '../data/models/exercise.dart';

const int maxExerciseNameLength = 40;

/// Valida o nome de um exercício; retorna a mensagem de erro ou `null`.
String? validateExerciseName(
  String raw,
  Iterable<Exercise> existing, {
  String? ignoreId,
}) {
  final name = raw.trim();
  if (name.isEmpty) return 'Informe o nome do exercício.';
  if (name.length > maxExerciseNameLength) {
    return 'Use no máximo $maxExerciseNameLength caracteres.';
  }
  final duplicate = existing.any(
    (e) => e.id != ignoreId && e.name.toLowerCase() == name.toLowerCase(),
  );
  if (duplicate) return 'Já existe um exercício com esse nome.';
  return null;
}
