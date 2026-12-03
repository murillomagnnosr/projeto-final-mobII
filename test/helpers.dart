export 'fakes/in_memory_workout_repository.dart';
export 'fakes/fake_auth_repository.dart';

import 'package:diario_treinos/data/models/exercise.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:diario_treinos/data/models/training_log.dart';
import 'package:diario_treinos/data/models/workout_set.dart';

import 'package:diario_treinos/data/auth/auth_session.dart';
import 'package:diario_treinos/data/auth/session_storage.dart';
import 'package:diario_treinos/data/models/user.dart';

import 'fakes/fake_auth_repository.dart';
import 'fakes/in_memory_workout_repository.dart';

InMemoryWorkoutRepository newRepository() => InMemoryWorkoutRepository();

/// Sessão de teste; por padrão já logada como murillo.
Future<AuthSession> newSession({
  bool signedIn = true,
  FakeAuthRepository? auth,
}) async {
  final session = AuthSession(
    auth ?? FakeAuthRepository(),
    InMemorySessionStorage(
      signedIn
          ? const SessionData(token: 'token-murillo', user: murillo)
          : null,
    ),
  );
  await session.restore();
  return session;
}

/// Gerador de ids previsível: id-1, id-2, ...
String Function() sequentialIds() {
  var next = 0;
  return () => 'id-${++next}';
}

Exercise exercise(
  String id,
  String name, [
  MuscleGroup group = MuscleGroup.peito,
  int? weekday,
]) => Exercise(
  id: id,
  name: name,
  muscleGroup: group,
  createdAt: DateTime(2026, 1, 1),
  weekday: weekday,
);

TrainingLog log(
  String id,
  String exerciseId,
  DateTime date,
  List<(int, double)> sets,
) => TrainingLog(
  id: id,
  exerciseId: exerciseId,
  date: date,
  sets: [for (final (r, w) in sets) WorkoutSet(reps: r, weightKg: w)],
);
