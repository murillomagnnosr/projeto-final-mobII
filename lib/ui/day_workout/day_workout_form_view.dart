import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../data/repositories/workout_repository.dart';
import '../exercise_list/exercise_list_viewmodel.dart';
import '../navigation/nav_buttons.dart';
import '../training_log_form/training_log_form_viewmodel.dart' show SetDraft;
import 'day_workout_form_viewmodel.dart';

/// Registro por dia da semana: todos os exercícios do dia num formulário.
class DayWorkoutFormView extends StatelessWidget {
  const DayWorkoutFormView({super.key});

  /// A rota devolve `true` quando o treino foi salvo.
  static Route<bool> route(DayPlan plan) => MaterialPageRoute(
    builder: (_) => ChangeNotifierProvider(
      create: (context) => DayWorkoutFormViewModel(
        context.read<WorkoutRepository>(),
        weekday: plan.weekday,
        exercises: plan.exercises,
        lastLogs: plan.lastLogs,
      ),
      child: const DayWorkoutFormView(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DayWorkoutFormViewModel>();
    final c = context.ds;

    return Scaffold(
      appBar: AppBar(
        leading: const NavBackButton(),
        title: Text('Treino de ${vm.dayName.toLowerCase()}'),
        actions: const [NavActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(DsSpacing.screenGutter),
        children: [
          DsCard(
            onTap: () => _pickDate(context, vm),
            leading: Icon(Icons.calendar_today, color: c.accent),
            title: 'Data do treino',
            subtitle: 'Só ${vm.dayName.toLowerCase()}s até hoje',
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
          const SizedBox(height: DsSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${vm.includedCount} de ${vm.entries.length} exercícios',
                  style: DsTypography.title.copyWith(color: c.textPrimary),
                ),
              ),
              DsStatusPill(
                label: 'Volume: ${formatKg(vm.previewVolume)}',
                tone: c.highlight,
                icon: Icons.fitness_center,
              ),
            ],
          ),
          Text(
            'Desmarque o que não fez. As séries vêm do último treino.',
            style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: DsSpacing.sm),
          for (final entry in vm.entries) ...[
            _ExerciseSection(key: ValueKey(entry.exercise.id), entry: entry),
            const SizedBox(height: DsSpacing.sm),
          ],
          TextFormField(
            initialValue: vm.notes,
            onChanged: vm.setNotes,
            maxLines: 3,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Observações do dia (opcional)',
              hintText: 'Ex.: treino rápido, aumentar carga no supino',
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
    DayWorkoutFormViewModel vm,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: vm.date,
      firstDate: DateTime(2000),
      lastDate: vm.today,
      selectableDayPredicate: vm.isSelectableDate,
    );
    if (picked != null) vm.setDate(picked);
  }

  Future<void> _save(BuildContext context, DayWorkoutFormViewModel vm) async {
    final navigator = Navigator.of(context);
    if (await vm.save()) navigator.pop(true);
  }
}

/// Um exercício do dia: "feito hoje" + séries.
class _ExerciseSection extends StatelessWidget {
  const _ExerciseSection({super.key, required this.entry});

  final DayExerciseEntry entry;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DayWorkoutFormViewModel>();
    final c = context.ds;
    final id = entry.exercise.id;
    return DsCard(
      highlighted: entry.included,
      leading: Checkbox(
        key: ValueKey('done-$id'),
        value: entry.included,
        onChanged: (v) => vm.setIncluded(id, v ?? false),
      ),
      title: entry.exercise.name,
      subtitle: entry.included
          ? '${entry.exercise.muscleGroup.label} · '
                'volume ${formatKg(entry.volume)}'
          : 'Não feito hoje: não será salvo',
      child: entry.included
          ? Column(
              children: [
                for (var i = 0; i < entry.drafts.length; i++)
                  _SetRow(
                    key: ValueKey('set-$id-${entry.drafts[i].key}'),
                    exerciseId: id,
                    index: i,
                    draft: entry.drafts[i],
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DsButtonFactory.ghost(
                    label: 'Série',
                    icon: Icons.add,
                    onPressed: () => vm.addSet(id),
                  ),
                ),
              ],
            )
          : Text(
              'Marque a caixa se fez este exercício.',
              style: DsTypography.bodySmall.copyWith(color: c.textSecondary),
            ),
    );
  }
}

/// Uma série: repetições × carga, com os campos do DS.
class _SetRow extends StatefulWidget {
  const _SetRow({
    super.key,
    required this.exerciseId,
    required this.index,
    required this.draft,
  });

  final String exerciseId;
  final int index;
  final SetDraft draft;

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final TextEditingController _reps = TextEditingController(
    text: widget.draft.reps,
  );
  late final TextEditingController _weight = TextEditingController(
    text: widget.draft.weight,
  );

  @override
  void dispose() {
    _reps.dispose();
    _weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DayWorkoutFormViewModel>();
    final watching = context.watch<DayWorkoutFormViewModel>();
    final c = context.ds;
    final id = widget.exerciseId;
    final key = widget.draft.key;
    const labelOffset = 25.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: labelOffset + 12),
            child: CircleAvatar(
              radius: 14,
              backgroundColor: c.accentSoft,
              foregroundColor: c.accent,
              child: Text('${widget.index + 1}', style: DsTypography.caption),
            ),
          ),
          const SizedBox(width: DsSpacing.xs),
          Expanded(
            child: DsTextField(
              fieldKey: ValueKey('reps-$id-$key'),
              label: 'Reps',
              controller: _reps,
              errorText: watching.repsError(id, key),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              onChanged: (value) => vm.updateReps(id, key, value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DsSpacing.xxs,
              labelOffset + 18,
              DsSpacing.xxs,
              0,
            ),
            child: Text('×', style: TextStyle(color: c.textSecondary)),
          ),
          Expanded(
            child: DsTextField(
              fieldKey: ValueKey('weight-$id-$key'),
              label: 'Carga',
              controller: _weight,
              errorText: watching.weightError(id, key),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              textInputAction: TextInputAction.next,
              suffix: SizedBox(
                width: 36,
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    'kg',
                    style: DsTypography.label.copyWith(color: c.textSecondary),
                  ),
                ),
              ),
              onChanged: (value) => vm.updateWeight(id, key, value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: labelOffset + 4),
            child: IconButton(
              tooltip: 'Remover série',
              onPressed: watching.canRemoveSet(id)
                  ? () => vm.removeSet(id, key)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ),
        ],
      ),
    );
  }
}
