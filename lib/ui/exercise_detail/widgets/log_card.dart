import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../data/models/training_log.dart';

/// Cartão de um treino no histórico (`DsCard`): data, séries como
/// `DsStatusPill`, volume e observações. O recorde ganha borda de destaque.
class LogCard extends StatelessWidget {
  const LogCard({
    super.key,
    required this.log,
    required this.onTap,
    this.isRecord = false,
  });

  final TrainingLog log;
  final VoidCallback onTap;
  final bool isRecord;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return DsCard(
      onTap: onTap,
      highlighted: isRecord,
      leading: Icon(Icons.event, size: DsSizes.iconMd, color: c.accent),
      title: formatDate(log.date),
      subtitle:
          '${log.sets.length} séries · ${log.totalReps} reps · '
          'volume ${formatKg(log.totalVolume)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: DsSpacing.xs,
            runSpacing: DsSpacing.xs,
            children: [
              if (isRecord)
                DsStatusPill(
                  label: 'Recorde',
                  tone: c.highlight,
                  icon: Icons.emoji_events,
                ),
              for (var i = 0; i < log.sets.length; i++)
                DsStatusPill(
                  label:
                      '${i + 1}: ${log.sets[i].reps} × '
                      '${formatKg(log.sets[i].weightKg)}',
                  tone: c.accent,
                ),
            ],
          ),
          if (log.notes.isNotEmpty) ...[
            const SizedBox(height: DsSpacing.xs),
            Text(
              log.notes,
              style: DsTypography.bodySmall.copyWith(
                color: c.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
