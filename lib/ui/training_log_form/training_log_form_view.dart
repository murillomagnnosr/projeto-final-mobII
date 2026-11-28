import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../data/models/exercise.dart';
import '../../data/models/training_log.dart';
import '../../data/repositories/workout_repository.dart';
import 'training_log_form_viewmodel.dart';

/// Formulário para registrar (ou editar) as séries e cargas de um treino.
class TrainingLogFormView extends StatelessWidget {
  const TrainingLogFormView({super.key, required this.exerciseName});

  final String exerciseName;

  /// A rota devolve `true` quando o treino foi salvo.
  static Route<bool> route({
    required Exercise exercise,
    TrainingLog? initial,
    TrainingLog? lastLog,
  }) => MaterialPageRoute(
    builder: (_) => ChangeNotifierProvider(
      create: (context) => TrainingLogFormViewModel(
        context.read<WorkoutRepository>(),
        exerciseId: exercise.id,
        initial: initial,
        lastLog: lastLog,
      ),
      child: TrainingLogFormView(exerciseName: exercise.name),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TrainingLogFormViewModel>();
    final c = context.ds;
    final sets = vm.sets;

    return Scaffold(
      appBar: AppBar(
        title: Text(vm.isEditing ? 'Editar treino' : 'Registrar treino'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(DsSpacing.screenGutter),
        children: [
          Text(
            exerciseName,
            style: DsTypography.headline.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: DsSpacing.md),
          DsCard(
            onTap: () => _pickDate(context, vm),
            leading: Icon(Icons.calendar_today, color: c.accent),
            title: 'Data do treino',
            subtitle: 'Toque para alterar',
            child: Row(
              children: [
                DsStatusPill(
                  label: formatDate(vm.date),
                  tone: c.accent,
                  icon: Icons.event,
                ),
                const Spacer(),
                Icon(Icons.edit_calendar, color: c.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.lg),
          Row(
            children: [
              Text(
                'Séries',
                style: DsTypography.title.copyWith(color: c.textPrimary),
              ),
              const Spacer(),
              DsStatusPill(
                label: 'Volume: ${formatKg(vm.previewVolume)}',
                tone: c.highlight,
                icon: Icons.fitness_center,
              ),
            ],
          ),
          if (vm.prefilledFromLastLog)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xxs),
              child: Text(
                'Preenchido com o último treino. Ajuste as cargas e repetições.',
                style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
              ),
            ),
          const SizedBox(height: DsSpacing.sm),
          for (var i = 0; i < sets.length; i++)
            _SetRow(key: ValueKey(sets[i].key), index: i, draft: sets[i]),
          Align(
            alignment: Alignment.centerLeft,
            child: DsButtonFactory.ghost(
              label: 'Adicionar série',
              icon: Icons.add,
              onPressed: vm.canAddSet ? vm.addSet : null,
            ),
          ),
          const SizedBox(height: DsSpacing.sm),
          TextFormField(
            initialValue: vm.notes,
            onChanged: vm.setNotes,
            maxLines: 3,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Observações (opcional)',
              hintText: 'Ex.: senti o ombro, aumentar carga na próxima',
            ),
          ),
          if (vm.error != null)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: DsStatusPill(
                label: vm.error!,
                tone: c.danger,
                icon: Icons.error_outline,
              ),
            ),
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
            label: 'Salvar treino',
            icon: Icons.check,
            isLoading: vm.isLoading,
            onPressed: () => _save(context, vm),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    TrainingLogFormViewModel vm,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: vm.date,
      firstDate: DateTime(2000),
      lastDate: vm.today,
    );
    if (picked != null) vm.setDate(picked);
  }

  Future<void> _save(BuildContext context, TrainingLogFormViewModel vm) async {
    final navigator = Navigator.of(context);
    if (await vm.save()) navigator.pop(true);
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({super.key, required this.index, required this.draft});

  final int index;
  final SetDraft draft;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<TrainingLogFormViewModel>();
    final watching = context.watch<TrainingLogFormViewModel>();
    final c = context.ds;
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: DsSpacing.sm),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: c.accentSoft,
              foregroundColor: c.accent,
              child: Text('${index + 1}'),
            ),
          ),
          const SizedBox(width: DsSpacing.sm),
          Expanded(
            child: TextFormField(
              key: ValueKey('reps-${draft.key}'),
              initialValue: draft.reps,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Repetições',
                errorText: watching.repsError(draft.key),
              ),
              onChanged: (value) => vm.updateReps(draft.key, value),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(DsSpacing.xs, 18, DsSpacing.xs, 0),
            child: Text('×'),
          ),
          Expanded(
            child: TextFormField(
              key: ValueKey('weight-${draft.key}'),
              initialValue: draft.weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Carga',
                suffixText: 'kg',
                errorText: watching.weightError(draft.key),
              ),
              onChanged: (value) => vm.updateWeight(draft.key, value),
            ),
          ),
          IconButton(
            tooltip: 'Remover série',
            onPressed: watching.canRemoveSet
                ? () => vm.removeSet(draft.key)
                : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ],
      ),
    );
  }
}
