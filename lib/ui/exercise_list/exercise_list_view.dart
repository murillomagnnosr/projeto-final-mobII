import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/weekdays.dart';
import '../../data/auth/auth_session.dart';
import '../../data/models/exercise.dart';
import '../day_workout/day_view.dart';
import '../navigation/nav_buttons.dart';
import '../shared/empty_state.dart';
import '../shared/error_banner.dart';
import 'exercise_actions.dart';
import 'exercise_list_viewmodel.dart';
import 'widgets/exercise_tile.dart';

/// Aba "Treinos": a semana de treino, de segunda a sexta. Cada dia mostra a
/// combinação de exercícios; o registro é feito por dia. O ViewModel vem do
/// `HomeShell`, compartilhado com as abas Recordes e Perfil.
class ExerciseListView extends StatelessWidget {
  const ExerciseListView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExerciseListViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diário de Treinos'),
        actions: const [NavActions(showHome: false)],
        bottom: loadingBar(vm.isLoading && vm.summaries.isNotEmpty),
      ),
      floatingActionButton: vm.summaries.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => ExerciseActions.add(context, vm),
              icon: const Icon(Icons.add),
              label: const Text('Exercício'),
            ),
      body: _buildBody(context, vm),
    );
  }

  Widget _buildBody(BuildContext context, ExerciseListViewModel vm) {
    if (vm.error != null && vm.summaries.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Não foi possível carregar',
        message:
            '${vm.error!}\n\nSuba o servidor com '
            '"dart run tool/mock_server.dart" e tente de novo.',
        actions: [
          DsButtonFactory.primary(
            label: 'Tentar de novo',
            icon: Icons.refresh,
            onPressed: vm.load,
            expanded: false,
          ),
        ],
      );
    }
    if (vm.summaries.isEmpty && vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.isEmpty) {
      return EmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Monte sua semana de treino',
        message:
            'Cadastre exercícios e distribua entre segunda e sexta. '
            'Depois, registre o treino de cada dia.',
        actions: [
          DsButtonFactory.primary(
            label: 'Adicionar exercício',
            icon: Icons.add,
            onPressed: () => ExerciseActions.add(context, vm),
            expanded: false,
          ),
        ],
      );
    }

    final unassigned = vm.unassigned;
    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          DsSpacing.screenGutter,
          DsSpacing.xs,
          DsSpacing.screenGutter,
          DsSpacing.xxl * 2,
        ),
        children: [
          if (vm.error != null) ...[
            ErrorBanner(message: vm.error!, onRetry: vm.load),
            const SizedBox(height: DsSpacing.sm),
          ],
          _OverviewCard(
            firstName: context.watch<AuthSession>().user?.firstName,
            exercises: vm.summaries.length,
            logs: vm.totalLogs,
          ),
          const SizedBox(height: DsSpacing.sm),
          _BalanceCard(balance: vm.balance, unassigned: unassigned.length),
          const SizedBox(height: DsSpacing.lg),
          Text(
            'Semana de treino',
            style: DsTypography.title.copyWith(color: context.ds.textPrimary),
          ),
          const SizedBox(height: DsSpacing.xs),
          for (final plan in vm.week) ...[
            _DayCard(
              key: ValueKey('day-${plan.weekday}'),
              plan: plan,
              onOpen: () =>
                  Navigator.of(context)
                      .push(DayView.route(vm, plan.weekday))
                      .then((_) => vm.load()),
              onOpenExercise: (exercise) =>
                  ExerciseActions.openDetail(context, vm, exercise),
            ),
            const SizedBox(height: DsSpacing.xs),
          ],
          if (unassigned.isNotEmpty) ...[
            const SizedBox(height: DsSpacing.md),
            Text(
              'Sem dia definido',
              style: DsTypography.title.copyWith(color: context.ds.textPrimary),
            ),
            Text(
              'Escolha um dia (menu ⋮ → Mudar dia) para poder registrar.',
              style: DsTypography.bodySmall.copyWith(
                color: context.ds.textSecondary,
              ),
            ),
            const SizedBox(height: DsSpacing.xs),
            for (final summary in unassigned) ...[
              ExerciseTile(
                key: ValueKey(summary.exercise.id),
                summary: summary,
                onTap: () =>
                    ExerciseActions.openDetail(context, vm, summary.exercise),
                onMove: () => ExerciseActions.move(context, vm, summary),
                onDelete: () =>
                    ExerciseActions.delete(context, vm, summary.exercise),
              ),
              const SizedBox(height: DsSpacing.xs),
            ],
          ],
        ],
      ),
    );
  }
}

/// Cabeçalho da lista: saudação e totais (`DsCard` + `DsStatusPill`).
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.firstName,
    required this.exercises,
    required this.logs,
  });

  final String? firstName;
  final int exercises;
  final int logs;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return DsCard(
      highlighted: true,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.accentSoft,
          borderRadius: BorderRadius.circular(DsRadius.md),
        ),
        child: Icon(Icons.fitness_center, color: c.accent),
      ),
      title: firstName == null ? 'Seu diário' : 'Olá, $firstName!',
      subtitle: 'Seu diário de treinos',
      child: Wrap(
        spacing: DsSpacing.xs,
        runSpacing: DsSpacing.xs,
        children: [
          DsStatusPill(
            label: '$exercises ${exercises == 1 ? 'exercício' : 'exercícios'}',
            tone: c.accent,
            icon: Icons.list_alt,
          ),
          DsStatusPill(
            label:
                '$logs ${logs == 1 ? 'treino registrado' : 'treinos registrados'}',
            tone: c.highlight,
            icon: Icons.event_available,
          ),
        ],
      ),
    );
  }
}

/// Equilíbrio da distribuição: exercícios por dia e se está justa.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.unassigned});

  final WeekBalance balance;
  final int unassigned;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final balanced = balance.isBalanced;
    return DsCard(
      key: const ValueKey('balance-card'),
      leading: Icon(
        balanced ? Icons.balance : Icons.warning_amber_rounded,
        color: balanced ? c.success : c.warning,
      ),
      title: 'Distribuição da semana',
      subtitle: balanced
          ? 'Justa: diferença de até ${balance.tolerance} '
                '${balance.tolerance == 1 ? 'exercício' : 'exercícios'} entre o '
                'dia mais cheio e o mais vazio.'
          : balance.suggestion,
      child: Wrap(
        spacing: DsSpacing.xs,
        runSpacing: DsSpacing.xs,
        children: [
          DsStatusPill(
            label: balanced ? 'Equilibrada' : 'Desequilibrada',
            tone: balanced ? c.success : c.warning,
            icon: balanced ? Icons.check_circle_outline : Icons.error_outline,
          ),
          for (final day in trainingWeekdays)
            DsStatusPill(
              label: '${weekdayShort(day)} ${balance.counts[day]}',
              tone: switch (balance.counts[day]!) {
                0 => c.textSecondary,
                final n when !balanced && n == balance.busiestCount =>
                  c.warning,
                _ => c.accent,
              },
            ),
          if (unassigned > 0)
            DsStatusPill(
              label: '$unassigned sem dia',
              tone: c.danger,
              icon: Icons.help_outline,
            ),
        ],
      ),
    );
  }
}

/// Um dia da semana: combinação de grupos, exercícios e último treino.
class _DayCard extends StatelessWidget {
  const _DayCard({
    super.key,
    required this.plan,
    required this.onOpen,
    required this.onOpenExercise,
  });

  final DayPlan plan;
  final VoidCallback onOpen;
  final ValueChanged<Exercise> onOpenExercise;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final last = plan.lastSession;
    return DsCard(
      onTap: onOpen,
      highlighted: plan.isToday,
      leading: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: plan.isToday ? c.accent : c.accentSoft,
          borderRadius: BorderRadius.circular(DsRadius.md),
        ),
        child: Text(
          weekdayShort(plan.weekday),
          style: DsTypography.label.copyWith(
            color: plan.isToday ? c.textOnAccent : c.accent,
          ),
        ),
      ),
      title: plan.isToday ? '${plan.name} · hoje' : plan.name,
      subtitle: plan.isEmpty ? 'Sem exercícios (descanso)' : plan.combination,
      child: plan.isEmpty
          ? Text(
              'Toque para adicionar exercícios a este dia.',
              style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: DsSpacing.xs,
                  runSpacing: DsSpacing.xs,
                  children: [
                    for (final s in plan.summaries)
                      InkWell(
                        borderRadius: BorderRadius.circular(DsRadius.pill),
                        onTap: () => onOpenExercise(s.exercise),
                        child: DsStatusPill(
                          label: s.exercise.name,
                          tone: c.accent,
                          icon: Icons.fitness_center,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: DsSpacing.xs),
                Text(
                  last == null
                      ? 'Nenhum treino registrado ainda.'
                      : 'Último treino: ${formatDate(last)}',
                  style: DsTypography.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
    );
  }
}
