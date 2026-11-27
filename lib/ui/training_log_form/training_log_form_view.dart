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
    final theme = Theme.of(context);
    final sets = vm.sets;

    return Scaffold(
      appBar: AppBar(
        title: Text(vm.isEditing ? 'Editar treino' : 'Registrar treino'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(exerciseName, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Data do treino'),
              subtitle: Text(formatDate(vm.date)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: () => _pickDate(context, vm),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Séries', style: theme.textTheme.titleMedium),
              const Spacer(),
              Text(
                'Volume: ${formatKg(vm.previewVolume)}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          if (vm.prefilledFromLastLog)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Preenchido com o último treino. Ajuste as cargas e repetições.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 12),
          for (var i = 0; i < sets.length; i++)
            _SetRow(key: ValueKey(sets[i].key), index: i, draft: sets[i]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: vm.canAddSet ? vm.addSet : null,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar série'),
            ),
          ),
          const SizedBox(height: 12),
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
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                vm.error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: vm.isLoading ? null : () => _save(context, vm),
            icon: const Icon(Icons.check),
            label: const Text('Salvar treino'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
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
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: scheme.secondaryContainer,
              foregroundColor: scheme.onSecondaryContainer,
              child: Text('${index + 1}'),
            ),
          ),
          const SizedBox(width: 12),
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
            padding: EdgeInsets.fromLTRB(8, 10, 8, 0),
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
