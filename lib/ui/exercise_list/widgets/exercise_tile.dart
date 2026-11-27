import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../shared/app_theme.dart';
import '../exercise_list_viewmodel.dart';

/// Item da lista de exercícios: nome, grupo, último treino e tendência.
class ExerciseTile extends StatelessWidget {
  const ExerciseTile({
    super.key,
    required this.summary,
    required this.onTap,
    required this.onDelete,
  });

  final ExerciseSummary summary;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exercise = summary.exercise;
    final last = summary.lastLog;
    final sessions = summary.logCount == 1
        ? '1 treino'
        : '${summary.logCount} treinos';
    final subtitle = last == null
        ? '${exercise.muscleGroup.label} · nenhum treino ainda'
        : '${exercise.muscleGroup.label} · $sessions\n'
              'Último: ${formatKg(last.maxWeight)} em ${formatShortDate(last.date)}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        isThreeLine: last != null,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: Text(exercise.name.characters.first.toUpperCase()),
        ),
        title: Text(exercise.name, style: theme.textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TrendBadge(change: summary.lastChange),
            PopupMenuButton<String>(
              tooltip: 'Mais opções',
              onSelected: (_) => onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Excluir')),
              ],
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

class _TrendBadge extends StatelessWidget {
  const _TrendBadge({required this.change});

  final double? change;

  @override
  Widget build(BuildContext context) {
    final value = change;
    if (value == null) return const SizedBox.shrink();
    final (icon, color, text) = switch (value) {
      > 0 => (
        Icons.trending_up,
        TrendColors.up(context),
        '+${formatNumber(value)}',
      ),
      < 0 => (
        Icons.trending_down,
        TrendColors.down(context),
        formatNumber(value),
      ),
      _ => (
        Icons.trending_flat,
        Theme.of(context).colorScheme.onSurfaceVariant,
        '=',
      ),
    };
    return Tooltip(
      message: 'Variação de carga em relação ao treino anterior',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
