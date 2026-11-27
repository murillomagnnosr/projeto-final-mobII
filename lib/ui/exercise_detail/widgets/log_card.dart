import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../data/models/training_log.dart';

/// Cartão de um treino no histórico: data, séries, volume e observações.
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.event, size: 18, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text(formatDate(log.date), style: theme.textTheme.titleSmall),
                  const Spacer(),
                  if (isRecord)
                    Chip(
                      avatar: const Icon(Icons.emoji_events, size: 16),
                      label: const Text('Recorde'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: scheme.tertiaryContainer,
                      labelStyle: TextStyle(color: scheme.onTertiaryContainer),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < log.sets.length; i++)
                    _SetPill(
                      index: i + 1,
                      text:
                          '${log.sets[i].reps} × ${formatKg(log.sets[i].weightKg)}',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${log.sets.length} séries · ${log.totalReps} reps · '
                'volume ${formatKg(log.totalVolume)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (log.notes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  log.notes,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SetPill extends StatelessWidget {
  const _SetPill({required this.index, required this.text});

  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$index: $text',
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: scheme.onSecondaryContainer),
      ),
    );
  }
}
