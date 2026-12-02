import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../exercise_detail/exercise_detail_view.dart';
import '../exercise_list/exercise_list_viewmodel.dart';
import '../navigation/nav_buttons.dart';
import '../shared/empty_state.dart';
import '../shared/error_banner.dart';

/// Aba "Recordes": recorde pessoal e evolução de cada exercício, do que mais
/// evoluiu para o que menos evoluiu.
class RecordsView extends StatelessWidget {
  const RecordsView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExerciseListViewModel>();
    final ranking = vm.progressRanking;
    return Scaffold(
      appBar: AppBar(
        leading: const TabBackButton(),
        title: const Text('Recordes'),
        actions: const [NavActions()],
        bottom: loadingBar(vm.isLoading && ranking.isNotEmpty),
      ),
      body: ranking.isEmpty
          ? EmptyState(
              icon: Icons.emoji_events_outlined,
              title: vm.isLoading ? 'Carregando…' : 'Sem recordes ainda',
              message:
                  'Registre treinos na aba "Treinos" para ver seus recordes '
                  'e quanto cada exercício evoluiu.',
            )
          : RefreshIndicator(
              onRefresh: vm.load,
              child: ListView(
                padding: const EdgeInsets.all(DsSpacing.screenGutter),
                children: [
                  if (vm.error != null) ...[
                    ErrorBanner(message: vm.error!, onRetry: vm.load),
                    const SizedBox(height: DsSpacing.sm),
                  ],
                  _Highlight(top: ranking.first),
                  const SizedBox(height: DsSpacing.lg),
                  Text(
                    'Ranking de evolução',
                    style: DsTypography.title.copyWith(
                      color: context.ds.textPrimary,
                    ),
                  ),
                  const SizedBox(height: DsSpacing.xs),
                  for (var i = 0; i < ranking.length; i++) ...[
                    _RecordCard(position: i + 1, summary: ranking[i]),
                    const SizedBox(height: DsSpacing.xs),
                  ],
                ],
              ),
            ),
    );
  }
}

/// Destaque do exercício que mais evoluiu.
class _Highlight extends StatelessWidget {
  const _Highlight({required this.top});

  final ExerciseSummary top;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final progress = top.progressPercent;
    return DsCard(
      highlighted: true,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.highlight.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(DsRadius.md),
        ),
        child: Icon(Icons.emoji_events, color: c.highlight),
      ),
      title: 'Maior evolução',
      subtitle: top.exercise.name,
      onTap: () => _openDetail(context, top),
      child: Wrap(
        spacing: DsSpacing.xs,
        runSpacing: DsSpacing.xs,
        children: [
          if (progress != null)
            DsStatusPill(
              label: _percent(progress),
              tone: progress >= 0 ? c.success : c.danger,
              icon: progress >= 0 ? Icons.trending_up : Icons.trending_down,
            ),
          if (top.firstLog != null && top.lastLog != null)
            DsStatusPill(
              label:
                  '${formatKg(top.firstLog!.maxWeight)} → '
                  '${formatKg(top.lastLog!.maxWeight)}',
              tone: c.accent,
              icon: Icons.fitness_center,
            ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.position, required this.summary});

  final int position;
  final ExerciseSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final progress = summary.progressPercent;
    return DsCard(
      onTap: () => _openDetail(context, summary),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: c.accentSoft,
        foregroundColor: c.accent,
        child: Text('$positionº', style: DsTypography.label),
      ),
      title: summary.exercise.name,
      subtitle:
          '${summary.exercise.muscleGroup.label} · '
          '${summary.logCount} ${summary.logCount == 1 ? 'treino' : 'treinos'}',
      child: Wrap(
        spacing: DsSpacing.xs,
        runSpacing: DsSpacing.xs,
        children: [
          DsStatusPill(
            label: 'Recorde ${formatKg(summary.personalRecord ?? 0)}',
            tone: c.highlight,
            icon: Icons.emoji_events,
          ),
          DsStatusPill(
            label: progress == null ? 'Sem evolução ainda' : _percent(progress),
            tone: progress == null
                ? c.textSecondary
                : progress >= 0
                ? c.success
                : c.danger,
            icon: progress == null
                ? Icons.hourglass_empty
                : progress >= 0
                ? Icons.trending_up
                : Icons.trending_down,
          ),
        ],
      ),
    );
  }
}

String _percent(double value) =>
    '${value >= 0 ? '+' : ''}${formatNumber(value)}%';

Future<void> _openDetail(BuildContext context, ExerciseSummary summary) async {
  final vm = context.read<ExerciseListViewModel>();
  await Navigator.of(context).push(ExerciseDetailView.route(summary.exercise));
  await vm.load();
}
