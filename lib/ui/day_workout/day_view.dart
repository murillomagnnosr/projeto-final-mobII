import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../exercise_list/exercise_actions.dart';
import '../exercise_list/exercise_list_viewmodel.dart';
import '../exercise_list/widgets/exercise_tile.dart';
import '../navigation/nav_buttons.dart';
import '../shared/hero_banner.dart';
import 'day_workout_form_view.dart';

/// Tela de um dia da semana: a combinação de exercícios do dia, com
/// "Mudar dia" em cada um, e o botão para registrar o treino do dia.
class DayView extends StatelessWidget {
  const DayView({super.key, required this.weekday});

  /// 1 = segunda … 5 = sexta.
  final int weekday;

  /// Reaproveita o ViewModel das abas (esta tela fica empilhada por cima
  /// delas e não enxerga o Provider do `HomeShell`).
  static Route<void> route(ExerciseListViewModel vm, int weekday) =>
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: vm,
          child: DayView(weekday: weekday),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExerciseListViewModel>();
    final plan = vm.dayPlan(weekday);
    final c = context.ds;
    final last = plan.lastSession;

    return Scaffold(
      appBar: AppBar(
        leading: const NavBackButton(),
        title: Text(plan.name),
        actions: const [NavActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(DsSpacing.screenGutter),
        children: [
          HeroBanner(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.isToday ? 'Treino de hoje' : 'Treino de ${plan.name}',
                  style: DsTypography.caption.copyWith(
                    color: HeroBanner.onColor.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: DsSpacing.xxs),
                Text(
                  plan.isEmpty ? 'Dia de descanso' : plan.combination,
                  style: DsTypography.headline.copyWith(
                    color: HeroBanner.onColor,
                  ),
                ),
                const SizedBox(height: DsSpacing.sm),
                Wrap(
                  spacing: DsSpacing.xs,
                  runSpacing: DsSpacing.xs,
                  children: [
                    HeroPill(
                      label:
                          '${plan.summaries.length} '
                          '${plan.summaries.length == 1 ? 'exercício' : 'exercícios'}',
                      icon: Icons.list_alt,
                    ),
                    HeroPill(
                      label: last == null
                          ? 'Nenhum treino ainda'
                          : 'Último: ${formatDate(last)}',
                      icon: Icons.history,
                    ),
                    if (plan.status == DayStatus.done)
                      const HeroPill(
                        label: 'Feito nesta semana',
                        icon: Icons.check_circle,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Exercícios do dia',
                  style: DsTypography.title.copyWith(color: c.textPrimary),
                ),
              ),
              DsButtonFactory.ghost(
                label: 'Adicionar',
                icon: Icons.add,
                onPressed: () =>
                    ExerciseActions.add(context, vm, weekday: weekday),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          if (plan.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.lg),
              child: Text(
                'Nenhum exercício em ${plan.name.toLowerCase()}. Adicione um '
                'novo ou mova um exercício de outro dia (menu ⋮ → Mudar dia).',
                textAlign: TextAlign.center,
                style: DsTypography.body.copyWith(color: c.textSecondary),
              ),
            ),
          for (final (i, summary) in plan.summaries.indexed) ...[
            ExerciseTile(
              key: ValueKey(summary.exercise.id),
              summary: summary,
              position: i + 1,
              onTap: () =>
                  ExerciseActions.openDetail(context, vm, summary.exercise),
              onMove: () => ExerciseActions.move(context, vm, summary),
              onDelete: () =>
                  ExerciseActions.delete(context, vm, summary.exercise),
            ),
            const SizedBox(height: DsSpacing.xs),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DsSpacing.screenGutter,
            DsSpacing.xs,
            DsSpacing.screenGutter,
            DsSpacing.md,
          ),
          child: DsButtonFactory.primary(
            label: 'Registrar treino',
            icon: Icons.edit_calendar,
            onPressed: plan.isEmpty
                ? null
                : () async {
                    final saved = await Navigator.of(context)
                        .push<bool>(DayWorkoutFormView.route(plan));
                    if (saved == true) await vm.load();
                  },
          ),
        ),
      ),
    );
  }
}
