import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/weekdays.dart';
import '../../data/models/exercise.dart';
import '../../data/models/progress_metric.dart';
import '../../data/models/training_log.dart';
import '../../data/repositories/workout_repository.dart';
import '../navigation/nav_buttons.dart';
import '../shared/error_banner.dart';
import '../shared/exercise_form_dialog.dart';
import '../training_log_form/training_log_form_view.dart';
import 'exercise_detail_viewmodel.dart';
import 'widgets/log_card.dart';
import 'widgets/progress_chart.dart';
import 'widgets/stat_card.dart';

enum _MenuAction { edit, delete }

/// Tela de um exercício: estatísticas, gráfico de evolução e histórico.
class ExerciseDetailView extends StatelessWidget {
  const ExerciseDetailView({super.key});

  static Route<void> route(Exercise exercise) => MaterialPageRoute(
    builder: (_) => ChangeNotifierProvider(
      create: (context) =>
          ExerciseDetailViewModel(context.read<WorkoutRepository>(), exercise)
            ..load(),
      child: const ExerciseDetailView(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExerciseDetailViewModel>();
    return Scaffold(
      appBar: AppBar(
        leading: const NavBackButton(),
        title: Text(vm.exercise.name),
        bottom: loadingBar(vm.isLoading && vm.hasLogs),
        actions: [
          const NavActions(),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) => switch (action) {
              _MenuAction.edit => _editExercise(context),
              _MenuAction.delete => _deleteExercise(context),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _MenuAction.edit,
                child: Text('Editar exercício'),
              ),
              PopupMenuItem(
                value: _MenuAction.delete,
                child: Text('Excluir exercício'),
              ),
            ],
          ),
        ],
      ),
      body: vm.isLoading && !vm.hasLogs
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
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
                  _WeekdayCard(weekday: vm.exercise.weekday),
                  const SizedBox(height: DsSpacing.sm),
                  _StatsRow(vm: vm),
                  const SizedBox(height: DsSpacing.sm),
                  _ChartCard(vm: vm),
                  const SizedBox(height: DsSpacing.lg),
                  Text(
                    'Histórico',
                    style: DsTypography.title.copyWith(
                      color: context.ds.textPrimary,
                    ),
                  ),
                  const SizedBox(height: DsSpacing.xs),
                  if (!vm.hasLogs)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: DsSpacing.lg,
                      ),
                      child: Text(
                        'Nenhum treino registrado. Os treinos são registrados '
                        'pelo dia da semana, na aba Treinos.',
                        textAlign: TextAlign.center,
                        style: DsTypography.body.copyWith(
                          color: context.ds.textSecondary,
                        ),
                      ),
                    ),
                  for (final log in vm.history) ...[
                    _DismissibleLog(
                      log: log,
                      isRecord: log.id == vm.personalRecordLogId,
                      onTap: () => _openForm(context, initial: log),
                    ),
                    const SizedBox(height: DsSpacing.xs),
                  ],
                ],
              ),
            ),
    );
  }

  /// Corrige um treino já registrado (novos treinos são registrados pelo dia
  /// da semana, na aba Treinos).
  Future<void> _openForm(BuildContext context, {TrainingLog? initial}) async {
    final vm = context.read<ExerciseDetailViewModel>();
    final saved = await Navigator.of(context).push<bool>(
      TrainingLogFormView.route(
        exercise: vm.exercise,
        initial: initial,
        lastLog: vm.lastLog,
      ),
    );
    if (saved == true) await vm.load();
  }

  Future<void> _editExercise(BuildContext context) async {
    final vm = context.read<ExerciseDetailViewModel>();
    await showExerciseFormDialog(
      context,
      title: 'Editar exercício',
      initialName: vm.exercise.name,
      initialGroup: vm.exercise.muscleGroup,
      initialWeekday: vm.exercise.weekday,
      onSubmit: vm.updateExercise,
    );
  }

  Future<void> _deleteExercise(BuildContext context) async {
    final vm = context.read<ExerciseDetailViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Excluir "${vm.exercise.name}"?',
      message: 'Todo o histórico de treinos deste exercício será apagado.',
    );
    if (!confirmed) return;
    final error = await vm.deleteExercise();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    navigator.pop();
  }
}

/// Em que dia da semana o exercício é treinado (e onde registrar).
class _WeekdayCard extends StatelessWidget {
  const _WeekdayCard({required this.weekday});

  final int? weekday;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    final hasDay = isTrainingWeekday(weekday);
    return DsCard(
      leading: Icon(
        hasDay ? Icons.calendar_today : Icons.event_busy,
        color: hasDay ? c.accent : c.warning,
      ),
      title: hasDay ? 'Treina na ${weekdayName(weekday!)}' : 'Sem dia definido',
      subtitle: hasDay
          ? 'Novos treinos: aba Treinos → ${weekdayName(weekday!)}. '
                'Toque num treino do histórico para corrigir.'
          : 'Escolha um dia em ⋮ → Editar exercício para poder registrar.',
      child: const SizedBox.shrink(),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.vm});

  final ExerciseDetailViewModel vm;

  @override
  Widget build(BuildContext context) {
    final record = vm.personalRecord;
    final progress = vm.progressPercent;
    final progressColor = progress == null
        ? null
        : progress >= 0
        ? context.ds.success
        : context.ds.danger;
    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: 'Recorde',
            value: record == null ? '—' : formatKg(record),
            icon: Icons.emoji_events_outlined,
          ),
        ),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: StatCard(
            label: 'Treinos',
            value: '${vm.sessionCount}',
            icon: Icons.event_repeat,
          ),
        ),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: StatCard(
            label: 'Evolução',
            value: progress == null
                ? '—'
                : '${progress >= 0 ? '+' : ''}${formatNumber(progress)}%',
            icon: Icons.show_chart,
            valueColor: progressColor,
          ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.vm});

  final ExerciseDetailViewModel vm;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return DsCard(
      leading: Icon(Icons.show_chart, color: c.accent),
      title: 'Gráfico de evolução',
      subtitle: vm.metric.description,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: DsSpacing.xs,
            runSpacing: DsSpacing.xs,
            children: [
              for (final metric in ProgressMetric.values)
                ChoiceChip(
                  label: Text(metric.label),
                  selected: vm.metric == metric,
                  onSelected: (_) => vm.selectMetric(metric),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          SizedBox(
            height: 220,
            child: Padding(
              padding: const EdgeInsets.only(right: DsSpacing.xs),
              child: ProgressChart(points: vm.points, metric: vm.metric),
            ),
          ),
        ],
      ),
    );
  }
}

class _DismissibleLog extends StatelessWidget {
  const _DismissibleLog({
    required this.log,
    required this.isRecord,
    required this.onTap,
  });

  final TrainingLog log;
  final bool isRecord;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return Dismissible(
      key: ValueKey(log.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: DsSpacing.lg),
        decoration: BoxDecoration(
          color: c.danger.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(DsRadius.lg),
        ),
        child: Icon(Icons.delete_outline, color: c.danger),
      ),
      onDismissed: (_) async {
        final vm = context.read<ExerciseDetailViewModel>();
        final messenger = ScaffoldMessenger.of(context);
        void show(String text, {SnackBarAction? action}) => messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text), action: action));

        final error = await vm.deleteLog(log.id);
        if (error != null) return show(error);
        show(
          'Treino de ${formatDate(log.date)} excluído.',
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () async {
              final restoreError = await vm.restoreLog(log);
              if (restoreError != null) show(restoreError);
            },
          ),
        );
      },
      child: LogCard(log: log, isRecord: isRecord, onTap: onTap),
    );
  }
}
