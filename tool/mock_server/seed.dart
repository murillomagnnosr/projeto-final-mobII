// Dados iniciais do servidor mock: 5 exercícios com 10 semanas de treinos.
//
// Fica no servidor (e não no app) para que o app só conheça os dados que
// vêm da API. Os ids são previsíveis (ex-1, log-1-1, ...) para facilitar
// testes e chamadas manuais com curl.

/// Quantidade de semanas de histórico gerado para cada exercício.
const seedWeeks = 10;

/// Exercícios e registros de treino em JSON, prontos para o servidor.
class SeedData {
  const SeedData(this.exercises, this.logs);

  final List<Map<String, dynamic>> exercises;
  final List<Map<String, dynamic>> logs;
}

/// Gera o seed relativo a [now]: o treino mais recente de cada exercício
/// cai nos últimos dias, e os anteriores, uma semana antes cada um.
SeedData buildSeed(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  const specs = [
    ('Supino reto', 'peito', 40.0, 2.5, 10),
    ('Agachamento livre', 'pernas', 60.0, 5.0, 8),
    ('Remada curvada', 'costas', 35.0, 2.5, 10),
    ('Desenvolvimento com halteres', 'ombros', 12.0, 1.0, 12),
    ('Rosca direta', 'biceps', 10.0, 1.0, 12),
  ];

  final exercises = <Map<String, dynamic>>[];
  final logs = <Map<String, dynamic>>[];

  for (var i = 0; i < specs.length; i++) {
    final (name, group, start, step, reps) = specs[i];
    final exerciseId = 'ex-${i + 1}';
    exercises.add({
      'id': exerciseId,
      'name': name,
      'muscleGroup': group,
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
        'date': today
            .subtract(Duration(days: (seedWeeks - 1 - week) * 7 + i))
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
