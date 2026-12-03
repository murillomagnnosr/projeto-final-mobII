import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../exercise_list_viewmodel.dart';

/// Item da lista de exercícios (`DsCard`): nome, grupo, último treino e
/// tendência da carga (`DsStatusPill`).
class ExerciseTile extends StatelessWidget {
  const ExerciseTile({
    super.key,
    required this.summary,
    required this.onTap,
    required this.onDelete,
    this.onMove,
    this.position,
  });

  final ExerciseSummary summary;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  /// "Mudar dia" no menu (distribuição manual); oculto se null.
  final VoidCallback? onMove;

  /// Posição na ordem do treino do dia (1, 2…); sem ela, mostra a inicial.
  final int? position;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final exercise = summary.exercise;
    final last = summary.lastLog;
    final sessions = switch (summary.logCount) {
      0 => 'nenhum treino ainda',
      1 => '1 treino',
      final n => '$n treinos',
    };

    return DsCard(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: position == null ? c.accentSoft : c.accent,
        foregroundColor: position == null ? c.accent : c.textOnAccent,
        child: Text(
          position?.toString() ?? exercise.name.characters.first.toUpperCase(),
          style: DsTypography.subtitle.copyWith(
            color: position == null ? c.accent : c.textOnAccent,
          ),
        ),
      ),
      title: exercise.name,
      subtitle: '${exercise.muscleGroup.label} · $sessions',
      child: Row(
        children: [
          Expanded(
            child: Text(
              last == null
                  ? 'Nenhum treino registrado ainda.'
                  : 'Último: ${formatKg(last.maxWeight)} '
                        'em ${formatShortDate(last.date)}',
              style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
            ),
          ),
          _TrendPill(change: summary.lastChange),
          SizedBox(
            width: DsSizes.minTouchTarget,
            height: DsSizes.minTouchTarget,
            child: PopupMenuButton<String>(
              tooltip: 'Mais opções',
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.more_vert,
                size: DsSizes.iconMd,
                color: c.textSecondary,
              ),
              onSelected: (action) =>
                  action == 'move' ? onMove?.call() : onDelete(),
              itemBuilder: (_) => [
                if (onMove != null)
                  const PopupMenuItem(value: 'move', child: Text('Mudar dia')),
                const PopupMenuItem(value: 'delete', child: Text('Excluir')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendPill extends StatelessWidget {
  const _TrendPill({required this.change});

  final double? change;

  @override
  Widget build(BuildContext context) {
    final value = change;
    if (value == null) return const SizedBox.shrink();
    final c = context.ds;
    final (icon, tone, text) = switch (value) {
      > 0 => (Icons.trending_up, c.success, '+${formatKg(value)}'),
      < 0 => (Icons.trending_down, c.danger, formatKg(value)),
      _ => (Icons.trending_flat, c.textSecondary, 'Igual'),
    };
    return Tooltip(
      message: 'Variação de carga em relação ao treino anterior',
      child: DsStatusPill(label: text, tone: tone, icon: icon),
    );
  }
}
