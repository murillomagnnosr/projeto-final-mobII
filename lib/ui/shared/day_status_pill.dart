import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

import '../exercise_list/exercise_list_viewmodel.dart';

/// Situação do dia na semana atual, como `DsStatusPill`.
class DayStatusPill extends StatelessWidget {
  const DayStatusPill({super.key, required this.status});

  final DayStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final (label, tone, icon) = switch (status) {
      DayStatus.done => ('Feito', c.success, Icons.check_circle),
      DayStatus.today => ('Hoje', c.highlight, Icons.today),
      DayStatus.pending => ('Pendente', c.warning, Icons.schedule),
      DayStatus.upcoming => ('Em breve', c.textSecondary, Icons.event),
      DayStatus.rest => ('Descanso', c.textSecondary, Icons.bedtime_outlined),
    };
    return DsStatusPill(label: label, tone: tone, icon: icon);
  }
}
