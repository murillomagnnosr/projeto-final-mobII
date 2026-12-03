import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

import '../../core/weekdays.dart';

/// Diálogo "Mudar dia": escolhe o dia de treino do exercício (ou "Sem dia").
///
/// Mostra quantos exercícios cada dia já tem, para a distribuição manual
/// ficar justa. Retorna `null` se cancelar; senão um record com o dia
/// escolhido (`weekday: null` = sem dia).
Future<({int? weekday})?> showWeekdayPicker(
  BuildContext context, {
  required String exerciseName,
  required int? current,
  required Map<int, int> dayCounts,
}) {
  final c = context.ds;
  return showDialog<({int? weekday})>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text('Dia de "$exerciseName"'),
      children: [
        for (final day in trainingWeekdays)
          SimpleDialogOption(
            key: ValueKey('move-to-$day'),
            onPressed: () => Navigator.of(context).pop((weekday: day)),
            child: Row(
              children: [
                Icon(
                  day == current
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: c.accent,
                  size: DsSizes.iconMd,
                ),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: Text(
                    weekdayName(day),
                    style: DsTypography.body.copyWith(color: c.textPrimary),
                  ),
                ),
                DsStatusPill(
                  label:
                      '${dayCounts[day] ?? 0} '
                      '${(dayCounts[day] ?? 0) == 1 ? 'exercício' : 'exercícios'}',
                  tone: c.textSecondary,
                ),
              ],
            ),
          ),
        SimpleDialogOption(
          key: const ValueKey('move-to-none'),
          onPressed: () => Navigator.of(context).pop((weekday: null)),
          child: Row(
            children: [
              Icon(
                current == null
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: c.textSecondary,
                size: DsSizes.iconMd,
              ),
              const SizedBox(width: DsSpacing.sm),
              Text(
                'Sem dia',
                style: DsTypography.body.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
