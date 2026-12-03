// Dados iniciais do servidor mock: 10 exercícios distribuídos de forma justa
// de segunda a sexta (2 por dia, em combinações clássicas de academia), com
// 10 semanas de treinos — cada treino cai no dia da semana do exercício.
//
// Fica no servidor (e não no app) para que o app só conheça os dados que
// vêm da API. Os ids são previsíveis (ex-1, log-1-1, ...) para facilitar
// testes e chamadas manuais com curl.

/// Quantidade de semanas de histórico gerado para cada exercício.
const seedWeeks = 10;

/// Dias de treino aceitos pela API: 1 = segunda … 5 = sexta.
const trainingWeekdays = {1, 2, 3, 4, 5};

/// (nome, grupo, carga inicial, incremento semanal, repetições, dia).
/// Os 5 primeiros mantêm os ids ex-1 … ex-5 das versões anteriores.
const _specs = [
  ('Supino reto', 'peito', 40.0, 2.5, 10, 1),
  ('Agachamento livre', 'pernas', 60.0, 5.0, 8, 3),
  ('Remada curvada', 'costas', 35.0, 2.5, 10, 2),
  ('Desenvolvimento com halteres', 'ombros', 12.0, 1.0, 12, 4),
  ('Rosca direta', 'biceps', 10.0, 1.0, 12, 2),
  ('Tríceps na polia', 'triceps', 20.0, 2.5, 12, 1),
  ('Leg press', 'pernas', 100.0, 10.0, 12, 3),
  ('Elevação lateral', 'ombros', 6.0, 0.5, 15, 4),
  ('Levantamento terra', 'costas', 60.0, 5.0, 6, 5),
  ('Abdominal na polia', 'abdomen', 20.0, 2.5, 15, 5),
];

/// Quantidade de exercícios do seed (conta com histórico).
final seedExerciseCount = _specs.length;

/// Exercícios e registros de treino em JSON, prontos para o servidor.
class SeedData {
  const SeedData(this.exercises, this.logs);

  final List<Map<String, dynamic>> exercises;
  final List<Map<String, dynamic>> logs;
}

/// Gera o seed relativo a [now]: o treino mais recente de cada exercício é
/// o último dia da semana dele até hoje; os anteriores, uma semana antes.
SeedData buildSeed(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final exercises = <Map<String, dynamic>>[];
  final logs = <Map<String, dynamic>>[];

  for (var i = 0; i < _specs.length; i++) {
    final (name, group, start, step, reps, weekday) = _specs[i];
    final exerciseId = 'ex-${i + 1}';
    final lastSession = today.subtract(
      Duration(days: (today.weekday - weekday) % 7),
    );
    exercises.add({
      'id': exerciseId,
      'name': name,
      'muscleGroup': group,
      'weekday': weekday,
      'createdAt': today
          .subtract(const Duration(days: seedWeeks * 7))
          .toIso8601String(),
    });

    for (var week = 0; week < seedWeeks; week++) {
      // Progressão linear com uma semana de "deload" no meio do ciclo.
      final progress = week >= 6 ? week - 1 : week;
      final weight = start + step * progress;
      logs.add({
        'id': 'log-${i + 1}-${week + 1}',
        'exerciseId': exerciseId,
        'date': lastSession
            .subtract(Duration(days: (seedWeeks - 1 - week) * 7))
            .toIso8601String(),
        'sets': [
          {'reps': reps, 'weightKg': weight},
          {'reps': reps, 'weightKg': weight},
          {'reps': reps - 2, 'weightKg': weight + step},
        ],
        'notes': week == 6 ? 'Semana de deload.' : '',
      });
    }
  }
  return SeedData(exercises, logs);
}

/// Contas de teste do mock. Entra-se com o usuário ou com o e-mail.
/// O murillo já vem com o histórico de exemplo; o admin começa vazio
/// (mostra que cada usuário só vê os próprios dados).
const seedUsers = [
  {
    'id': 'u-1',
    'username': 'murillo',
    'name': 'Murillo',
    'email': 'murillo@treino.dev',
    'password': '123456',
    'withSampleData': true,
  },
  {
    'id': 'u-2',
    'username': 'admin',
    'name': 'Administrador',
    'email': 'admin@treino.dev',
    'password': '123456',
    'withSampleData': false,
  },
];
