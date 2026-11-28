import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../../data/models/exercise.dart';
import '../../data/repositories/workout_repository.dart';
import '../auth/account_menu.dart';
import '../exercise_detail/exercise_detail_view.dart';
import '../shared/empty_state.dart';
import '../shared/error_banner.dart';
import '../shared/exercise_form_dialog.dart';
import 'exercise_list_viewmodel.dart';
import 'widgets/exercise_tile.dart';

/// Tela inicial: lista de exercícios do diário.
class ExerciseListView extends StatelessWidget {
  const ExerciseListView({super.key});

  /// Monta a tela com seu ViewModel (criado uma única vez pelo Provider).
  static Widget create() => ChangeNotifierProvider(
    create: (context) =>
        ExerciseListViewModel(context.read<WorkoutRepository>())..load(),
    child: const ExerciseListView(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExerciseListViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diário de Treinos'),
        actions: const [AccountMenu(), SizedBox(width: 8)],
        bottom: loadingBar(vm.isLoading && vm.summaries.isNotEmpty),
      ),
      floatingActionButton: vm.summaries.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addExercise(context),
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
        icon: Icons.fitness_center,
        title: 'Nenhum exercício ainda',
        message:
            'Cadastre seus exercícios e registre séries e cargas '
            'para acompanhar sua evolução.',
        actions: [
          DsButtonFactory.primary(
            label: 'Adicionar exercício',
            icon: Icons.add,
            onPressed: () => _addExercise(context),
            expanded: false,
          ),
        ],
      );
    }

    final visible = vm.visibleSummaries;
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
          if (vm.availableGroups.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Todos'),
                    selected: vm.filter == null,
                    onSelected: (_) => vm.selectFilter(null),
                  ),
                  for (final group in vm.availableGroups)
                    Padding(
                      padding: const EdgeInsets.only(left: DsSpacing.xs),
                      child: ChoiceChip(
                        label: Text(group.label),
                        selected: vm.filter == group,
                        onSelected: (_) => vm.selectFilter(group),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: DsSpacing.sm),
          ],
          for (final summary in visible) ...[
            ExerciseTile(
              key: ValueKey(summary.exercise.id),
              summary: summary,
              onTap: () => _openDetail(context, summary.exercise),
              onDelete: () => _deleteExercise(context, summary.exercise),
            ),
            const SizedBox(height: DsSpacing.xs),
          ],
        ],
      ),
    );
  }

  Future<void> _addExercise(BuildContext context) async {
    final vm = context.read<ExerciseListViewModel>();
    await showExerciseFormDialog(context, onSubmit: vm.addExercise);
  }

  Future<void> _openDetail(BuildContext context, Exercise exercise) async {
    final vm = context.read<ExerciseListViewModel>();
    await Navigator.of(context).push(ExerciseDetailView.route(exercise));
    await vm.load();
  }

  Future<void> _deleteExercise(BuildContext context, Exercise exercise) async {
    final vm = context.read<ExerciseListViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Excluir "${exercise.name}"?',
      message: 'Todo o histórico de treinos deste exercício será apagado.',
    );
    if (!confirmed) return;
    final error = await vm.deleteExercise(exercise.id);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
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
