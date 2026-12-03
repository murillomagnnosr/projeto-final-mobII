// Dados iniciais do servidor mock: a divisão semanal de treino do usuário,
// de segunda a sexta, com 10 semanas de histórico de exemplo — cada treino cai
// no dia da semana do exercício.
//
// Da divisão foram usados só nome, grupo muscular e dia. As cargas abaixo são
// valores de exemplo para o histórico e os gráficos (não vêm da divisão), e
// todo treino gerado tem o mesmo formato: 10, 10 e 8 repetições.
//
// Fica no servidor (e não no app) para que o app só conheça os dados que
// vêm da API. Os ids são previsíveis (ex-1, log-1-1, ...) para facilitar
// testes e chamadas manuais com curl.

/// Quantidade de semanas de histórico gerado para cada exercício.
const seedWeeks = 10;

/// Dias de treino aceitos pela API: 1 = segunda … 5 = sexta.
const trainingWeekdays = {1, 2, 3, 4, 5};

/// Repetições das séries geradas (10, 10 e a última com 2 a menos).
const _reps = 10;

/// (nome, grupo, dia, carga inicial de exemplo, incremento semanal).
/// Carga 0 = exercício com o peso do corpo (prancha, elevação de pernas...).
const _specs = [
  // Segunda — Peito + Tríceps
  ('Supino reto com barra', 'peito', 1, 40.0, 2.5),
  ('Supino inclinado com halteres', 'peito', 1, 14.0, 1.0),
  ('Crucifixo na máquina (peck deck)', 'peito', 1, 30.0, 2.5),
  ('Crossover na polia', 'peito', 1, 10.0, 1.0),
  ('Tríceps testa', 'triceps', 1, 15.0, 1.0),
  ('Tríceps corda', 'triceps', 1, 15.0, 1.0),
  ('Tríceps francês com halter', 'triceps', 1, 10.0, 1.0),
  // Terça — Costas + Bíceps
  ('Puxada frontal aberta', 'costas', 2, 40.0, 2.5),
  ('Remada curvada com barra', 'costas', 2, 35.0, 2.5),
  ('Remada baixa na polia', 'costas', 2, 40.0, 2.5),
  ('Remada unilateral com halter', 'costas', 2, 16.0, 1.0),
  ('Pulldown com braços estendidos', 'costas', 2, 20.0, 1.0),
  ('Rosca direta com barra', 'biceps', 2, 20.0, 1.0),
  ('Rosca alternada com halteres', 'biceps', 2, 10.0, 1.0),
  ('Rosca martelo', 'biceps', 2, 10.0, 1.0),
  // Quarta — Pernas (quadríceps, posteriores, glúteos e panturrilhas)
  ('Agachamento livre', 'pernas', 3, 60.0, 5.0),
  ('Leg press 45°', 'pernas', 3, 100.0, 10.0),
  ('Cadeira extensora', 'pernas', 3, 30.0, 2.5),
  ('Mesa flexora', 'pernas', 3, 25.0, 2.5),
  ('Cadeira flexora', 'pernas', 3, 25.0, 2.5),
  ('Stiff com halteres', 'pernas', 3, 14.0, 1.0),
  ('Elevação pélvica', 'pernas', 3, 40.0, 5.0),
  ('Panturrilha em pé', 'pernas', 3, 40.0, 5.0),
  ('Panturrilha sentada', 'pernas', 3, 30.0, 2.5),
  // Quinta — Ombros (deltoide anterior, lateral e posterior)
  ('Desenvolvimento com halteres', 'ombros', 4, 12.0, 1.0),
  ('Elevação lateral com halteres', 'ombros', 4, 6.0, 0.5),
  ('Elevação lateral na polia', 'ombros', 4, 5.0, 0.5),
  ('Crucifixo inverso na máquina', 'ombros', 4, 20.0, 2.5),
  ('Elevação frontal com halteres', 'ombros', 4, 6.0, 0.5),
  ('Face pull na polia', 'ombros', 4, 15.0, 1.0),
  // Sexta — Costas + Abdômen
  ('Puxada frontal com pegada neutra', 'costas', 5, 40.0, 2.5),
  ('Remada cavalinho', 'costas', 5, 30.0, 2.5),
  ('Remada articulada', 'costas', 5, 30.0, 2.5),
  ('Pullover na polia', 'costas', 5, 20.0, 1.0),
  ('Abdominal na polia com corda', 'abdomen', 5, 20.0, 2.5),
  ('Elevação de pernas', 'abdomen', 5, 0.0, 0.0),
  ('Prancha abdominal', 'abdomen', 5, 0.0, 0.0),
  ('Abdominal bicicleta', 'abdomen', 5, 0.0, 0.0),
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
    final (name, group, weekday, start, step) = _specs[i];
    const reps = _reps;
    final exerciseId = 'ex-${i + 1}';
    final lastSession = today.subtract(
      Duration(days: (today.weekday - weekday) % 7),
    );
    exercises.add({
      'id': exerciseId,
      'name': name,
      'muscleGroup': group,
      'weekday': weekday,
      // Um minuto entre cada exercício: o app ordena o dia pela data de
      // cadastro, então os exercícios aparecem na ordem do treino.
      'createdAt': today
          .subtract(const Duration(days: seedWeeks * 7))
          .add(Duration(minutes: i))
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
