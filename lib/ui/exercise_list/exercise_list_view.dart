import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/weekdays.dart';
import '../../data/auth/auth_session.dart';
import '../../data/models/exercise.dart';
import '../day_workout/day_view.dart';
import '../navigation/nav_buttons.dart';
import '../shared/day_status_pill.dart';
import '../shared/empty_state.dart';
import '../shared/error_banner.dart';
import '../shared/hero_banner.dart';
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

    void openDay(int weekday) =>
        Navigator.of(context)
            .push(DayView.route(vm, weekday))
            .then((_) => vm.load());

    final unassigned = vm.unassigned;
    final c = context.ds;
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
          _HeroCard(
            firstName: context.watch<AuthSession>().user?.firstName,
            exercises: vm.summaries.length,
            logs: vm.totalLogs,
            plan: vm.nextPlan,
            isWeekend: !isTrainingWeekday(vm.today.weekday),
            onOpen: openDay,
          ),
          const SizedBox(height: DsSpacing.md),
          _BalanceCard(
            balance: vm.balance,
            unassigned: unassigned.length,
            todayWeekday: vm.today.weekday,
          ),
          const SizedBox(height: DsSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Semana de treino',
                  style: DsTypography.title.copyWith(color: c.textPrimary),
                ),
              ),
              DsStatusPill(
                label: '${vm.doneThisWeek}/${vm.trainingDays} feitos',
                tone: vm.doneThisWeek == vm.trainingDays && vm.trainingDays > 0
                    ? c.success
                    : c.accent,
                icon: Icons.flag_outlined,
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          for (final plan in vm.week) ...[
            _DayCard(
              key: ValueKey('day-${plan.weekday}'),
              plan: plan,
              onOpen: () => openDay(plan.weekday),
              onOpenExercise: (exercise) =>
                  ExerciseActions.openDetail(context, vm, exercise),
            ),
            const SizedBox(height: DsSpacing.sm),
          ],
          if (unassigned.isNotEmpty) ...[
            const SizedBox(height: DsSpacing.md),
            Text(
              'Sem dia definido',
              style: DsTypography.title.copyWith(color: c.textPrimary),
            ),
            Text(
              'Escolha um dia (menu ⋮ → Mudar dia) para poder registrar.',
              style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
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

/// Destaque do topo: saudação, totais e o treino de hoje (ou o próximo).
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.firstName,
    required this.exercises,
    required this.logs,
    required this.plan,
    required this.isWeekend,
    required this.onOpen,
  });

  final String? firstName;
  final int exercises;
  final int logs;
  final DayPlan plan;
  final bool isWeekend;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final done = plan.status == DayStatus.done;
    final heading = isWeekend
        ? 'Fim de semana · próximo: ${plan.name}'
        : 'Treino de hoje · ${plan.name}';
    return HeroBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            firstName == null ? 'Seu diário' : 'Olá, $firstName!',
            style: DsTypography.headline.copyWith(color: HeroBanner.onColor),
          ),
          const SizedBox(height: DsSpacing.xs),
          Wrap(
            spacing: DsSpacing.xs,
            runSpacing: DsSpacing.xs,
            children: [
              HeroPill(
                label:
                    '$exercises ${exercises == 1 ? 'exercício' : 'exercícios'}',
                icon: Icons.list_alt,
              ),
              HeroPill(
                label:
                    '$logs ${logs == 1 ? 'treino registrado' : 'treinos registrados'}',
                icon: Icons.event_available,
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          Container(
            padding: const EdgeInsets.all(DsSpacing.md),
            decoration: BoxDecoration(
              color: HeroBanner.glass(0.14),
              borderRadius: BorderRadius.circular(DsRadius.md),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: HeroBanner.onColor,
                    borderRadius: BorderRadius.circular(DsRadius.md),
                  ),
                  child: Text(
                    weekdayShort(plan.weekday),
                    style: DsTypography.label.copyWith(color: c.accent),
                  ),
                ),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: DsTypography.caption.copyWith(
                          color: HeroBanner.onColor.withValues(alpha: 0.85),
                        ),
                      ),
                      Text(
                        plan.isEmpty ? 'Descanso' : plan.combination,
                        style: DsTypography.subtitle.copyWith(
                          color: HeroBanner.onColor,
                        ),
                      ),
                      if (!plan.isEmpty)
                        Text(
                          done
                              ? 'Feito nesta semana ✓'
                              : '${plan.summaries.length} exercícios',
                          style: DsTypography.bodySmall.copyWith(
                            color: HeroBanner.onColor.withValues(alpha: 0.85),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!plan.isEmpty) ...[
            const SizedBox(height: DsSpacing.md),
            SizedBox(
              width: double.infinity,
              height: DsSizes.buttonHeight,
              child: FilledButton.icon(
                key: const ValueKey('hero-open-day'),
                style: FilledButton.styleFrom(
                  backgroundColor: HeroBanner.onColor,
                  foregroundColor: DsColors.tideDeep,
                  shape: const StadiumBorder(),
                  textStyle: DsTypography.label,
                ),
                onPressed: () => onOpen(plan.weekday),
                icon: Icon(done ? Icons.visibility : Icons.play_arrow),
                label: Text(done ? 'Ver treino do dia' : 'Treinar agora'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Equilíbrio da distribuição: barras com os exercícios de cada dia.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.unassigned,
    required this.todayWeekday,
  });

  final WeekBalance balance;
  final int unassigned;
  final int todayWeekday;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final balanced = balance.isBalanced;
    final max = balance.busiestCount == 0 ? 1 : balance.busiestCount;
    const barArea = 64.0;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final day in trainingWeekdays)
                Expanded(
                  child: _Bar(
                    label: weekdayShort(day),
                    count: balance.counts[day]!,
                    height: barArea * balance.counts[day]! / max,
                    color: switch (balance.counts[day]!) {
                      0 => c.disabled,
                      final n when !balanced && n == balance.busiestCount =>
                        c.warning,
                      _ => day == todayWeekday ? c.highlight : c.accent,
                    },
                    maxHeight: barArea,
                  ),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.xs,
            runSpacing: DsSpacing.xs,
            children: [
              DsStatusPill(
                label: balanced ? 'Equilibrada' : 'Desequilibrada',
                tone: balanced ? c.success : c.warning,
                icon: balanced
                    ? Icons.check_circle_outline
                    : Icons.error_outline,
              ),
              if (isTrainingWeekday(todayWeekday))
                DsStatusPill(
                  label: 'Hoje',
                  tone: c.highlight,
                  icon: Icons.circle,
                ),
              if (unassigned > 0)
                DsStatusPill(
                  label: '$unassigned sem dia',
                  tone: c.danger,
                  icon: Icons.help_outline,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.count,
    required this.height,
    required this.color,
    required this.maxHeight,
  });

  final String label;
  final int count;
  final double height;
  final Color color;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return Semantics(
      label: '$label $count',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            '$count',
            style: DsTypography.label.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: DsSpacing.xxs),
          SizedBox(
            height: maxHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: DsMotion.normal,
                width: 24,
                height: height < 4 ? 4 : height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(DsRadius.sm),
                ),
              ),
            ),
          ),
          const SizedBox(height: DsSpacing.xxs),
          Text(
            label,
            style: DsTypography.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Um dia da semana, compacto: combinação, status, primeiros exercícios.
class _DayCard extends StatelessWidget {
  const _DayCard({
    super.key,
    required this.plan,
    required this.onOpen,
    required this.onOpenExercise,
  });

  /// Quantos exercícios aparecem no cartão antes do "+N".
  static const int preview = 3;

  final DayPlan plan;
  final VoidCallback onOpen;
  final ValueChanged<Exercise> onOpenExercise;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final last = plan.lastSession;
    final shown = plan.summaries.take(preview).toList();
    final hidden = plan.summaries.length - shown.length;
    final count = plan.summaries.length;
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
                Row(
                  children: [
                    DayStatusPill(status: plan.status),
                    const SizedBox(width: DsSpacing.xs),
                    Expanded(
                      child: Text(
                        '$count ${count == 1 ? 'exercício' : 'exercícios'}'
                        '${last == null ? '' : ' · último ${formatShortDate(last)}'}',
                        style: DsTypography.caption.copyWith(
                          color: c.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.chevron_right, color: c.textSecondary),
                  ],
                ),
                const SizedBox(height: DsSpacing.sm),
                Wrap(
                  spacing: DsSpacing.xs,
                  runSpacing: DsSpacing.xs,
                  children: [
                    for (final s in shown)
                      InkWell(
                        borderRadius: BorderRadius.circular(DsRadius.pill),
                        onTap: () => onOpenExercise(s.exercise),
                        child: DsStatusPill(
                          label: s.exercise.name,
                          tone: c.accent,
                        ),
                      ),
                    if (hidden > 0)
                      DsStatusPill(label: '+$hidden', tone: c.textSecondary),
                  ],
                ),
              ],
            ),
    );
  }
}
