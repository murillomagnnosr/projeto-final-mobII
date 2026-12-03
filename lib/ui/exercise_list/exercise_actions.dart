import 'package:flutter/material.dart';

import '../../data/models/exercise.dart';
import '../exercise_detail/exercise_detail_view.dart';
import '../shared/exercise_form_dialog.dart';
import '../shared/weekday_picker.dart';
import 'exercise_list_viewmodel.dart';

/// Ações de exercício usadas pela semana (aba Treinos) e pela tela do dia.
/// Recebem o ViewModel explicitamente porque a tela do dia é empilhada por
/// cima das abas e não enxerga o Provider delas.
abstract final class ExerciseActions {
  static Future<void> openDetail(
    BuildContext context,
    ExerciseListViewModel vm,
    Exercise exercise,
  ) async {
    await Navigator.of(context).push(ExerciseDetailView.route(exercise));
    await vm.load();
  }

  /// Cadastro com o dia já sugerido: [weekday] ou o dia mais vazio.
  static Future<void> add(
    BuildContext context,
    ExerciseListViewModel vm, {
    int? weekday,
  }) async {
    await showExerciseFormDialog(
      context,
      initialWeekday: weekday ?? vm.suggestedWeekday,
      dayCounts: vm.balance.counts,
      onSubmit: (name, group, day) => vm.addExercise(name, group, weekday: day),
    );
  }

  /// Distribuição manual: escolhe outro dia para o exercício.
  static Future<void> move(
    BuildContext context,
    ExerciseListViewModel vm,
    ExerciseSummary summary,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showWeekdayPicker(
      context,
      exerciseName: summary.exercise.name,
      current: summary.exercise.weekday,
      dayCounts: vm.balance.counts,
    );
    if (choice == null || choice.weekday == summary.exercise.weekday) return;
    final error = await vm.moveExercise(summary.exercise.id, choice.weekday);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  static Future<void> delete(
    BuildContext context,
    ExerciseListViewModel vm,
    Exercise exercise,
  ) async {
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
