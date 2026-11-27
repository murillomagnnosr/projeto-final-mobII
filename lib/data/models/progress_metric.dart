import 'training_log.dart';

/// Métrica usada no gráfico de evolução de um exercício.
enum ProgressMetric {
  maxWeight('Carga máx.', 'kg', 'Maior carga levantada em cada treino.'),
  oneRepMax(
    '1RM estimado',
    'kg',
    'Carga máxima estimada para 1 repetição (fórmula de Epley).',
  ),
  volume('Volume', 'kg', 'Soma de repetições × carga de todas as séries.'),
  reps('Repetições', 'reps', 'Total de repetições feitas no treino.');

  const ProgressMetric(this.label, this.unit, this.description);

  final String label;
  final String unit;
  final String description;

  double valueOf(TrainingLog log) => switch (this) {
    ProgressMetric.maxWeight => log.maxWeight,
    ProgressMetric.oneRepMax => log.bestEstimatedOneRepMax,
    ProgressMetric.volume => log.totalVolume,
    ProgressMetric.reps => log.totalReps.toDouble(),
  };
}

/// Um ponto do gráfico de evolução.
class ProgressPoint {
  const ProgressPoint(this.date, this.value);

  final DateTime date;
  final double value;
}
