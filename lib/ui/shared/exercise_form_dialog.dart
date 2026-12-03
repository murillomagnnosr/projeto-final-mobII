import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/validators.dart';
import '../../core/weekdays.dart';
import '../../data/models/muscle_group.dart';

/// Callback que tenta salvar e devolve a mensagem de erro (ou `null`).
/// [weekday] é o dia de treino escolhido (1 = segunda … 5 = sexta) ou null.
typedef ExerciseSubmit = Future<String?> Function(
  String name,
  MuscleGroup group,
  int? weekday,
);

/// Abre o diálogo de criação/edição de exercício.
///
/// O diálogo só fecha quando [onSubmit] retorna `null`; a validação fica no
/// ViewModel, o diálogo apenas exibe o erro. [dayCounts] mostra quantos
/// exercícios cada dia já tem, para a distribuição manual ficar justa.
Future<bool> showExerciseFormDialog(
  BuildContext context, {
  required ExerciseSubmit onSubmit,
  String title = 'Novo exercício',
  String initialName = '',
  MuscleGroup initialGroup = MuscleGroup.peito,
  int? initialWeekday,
  Map<int, int> dayCounts = const {},
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _ExerciseFormDialog(
      title: title,
      initialName: initialName,
      initialGroup: initialGroup,
      initialWeekday: initialWeekday,
      dayCounts: dayCounts,
      onSubmit: onSubmit,
    ),
  );
  return saved ?? false;
}

class _ExerciseFormDialog extends StatefulWidget {
  const _ExerciseFormDialog({
    required this.title,
    required this.initialName,
    required this.initialGroup,
    required this.initialWeekday,
    required this.dayCounts,
    required this.onSubmit,
  });

  final String title;
  final String initialName;
  final MuscleGroup initialGroup;
  final int? initialWeekday;
  final Map<int, int> dayCounts;
  final ExerciseSubmit onSubmit;

  @override
  State<_ExerciseFormDialog> createState() => _ExerciseFormDialogState();
}

class _ExerciseFormDialogState extends State<_ExerciseFormDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );
  final FocusNode _nameFocus = FocusNode();
  late MuscleGroup _group = widget.initialGroup;
  late int? _weekday = widget.initialWeekday;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // O DsTextField não tem `autofocus`; o foco é pedido após o 1º quadro.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nameFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final error = await widget.onSubmit(_name.text, _group, _weekday);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = error;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DsTextField(
              fieldKey: const ValueKey('exercise-name-field'),
              label: 'Nome',
              hint: 'Ex.: Supino reto',
              icon: Icons.fitness_center,
              controller: _name,
              focusNode: _nameFocus,
              errorText: _error,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                LengthLimitingTextInputFormatter(maxExerciseNameLength),
              ],
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: DsSpacing.md),
            Text(
              'Grupo muscular',
              style: DsTypography.label.copyWith(color: context.ds.textPrimary),
            ),
            const SizedBox(height: DsSpacing.xs),
            Wrap(
              spacing: DsSpacing.xs,
              runSpacing: DsSpacing.xs,
              children: [
                for (final group in MuscleGroup.values)
                  ChoiceChip(
                    label: Text(group.label),
                    selected: group == _group,
                    onSelected: (_) => setState(() => _group = group),
                  ),
              ],
            ),
            const SizedBox(height: DsSpacing.md),
            Text(
              'Dia de treino',
              style: DsTypography.label.copyWith(color: context.ds.textPrimary),
            ),
            if (widget.dayCounts.isNotEmpty)
              Text(
                'Entre parênteses, quantos exercícios o dia já tem.',
                style: DsTypography.caption.copyWith(
                  color: context.ds.textSecondary,
                ),
              ),
            const SizedBox(height: DsSpacing.xs),
            Wrap(
              spacing: DsSpacing.xs,
              runSpacing: DsSpacing.xs,
              children: [
                for (final day in trainingWeekdays)
                  ChoiceChip(
                    key: ValueKey('weekday-$day'),
                    label: Text(
                      widget.dayCounts.containsKey(day)
                          ? '${weekdayShort(day)} (${widget.dayCounts[day]})'
                          : weekdayShort(day),
                    ),
                    selected: _weekday == day,
                    onSelected: (_) => setState(() => _weekday = day),
                  ),
                ChoiceChip(
                  key: const ValueKey('weekday-none'),
                  label: const Text('Sem dia'),
                  selected: _weekday == null,
                  onSelected: (_) => setState(() => _weekday = null),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

/// Diálogo de confirmação genérico.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Excluir',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.ds.danger,
            foregroundColor: DsColors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
