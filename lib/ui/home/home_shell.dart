import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/workout_repository.dart';
import '../exercise_list/exercise_list_view.dart';
import '../exercise_list/exercise_list_viewmodel.dart';
import '../profile/profile_view.dart';
import '../records/records_view.dart';

/// Estrutura do app logado: três abas com a `DsNavigationBar` do DS Ponto,
/// no mesmo modelo da vitrine do design system.
///
/// As abas compartilham um único [ExerciseListViewModel] (criado aqui), então
/// um treino registrado em "Treinos" já aparece em "Recordes" e "Perfil".
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) =>
        ExerciseListViewModel(context.read<WorkoutRepository>())..load(),
    child: const HomeShell(),
  );

  static const tabs = [
    DsNavItem(
      label: 'Treinos',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center,
    ),
    DsNavItem(
      label: 'Recordes',
      icon: Icons.emoji_events_outlined,
      selectedIcon: Icons.emoji_events,
    ),
    DsNavItem(
      label: 'Perfil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Aba selecionada: estado só de tela, por isso fica na View.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack mantém a rolagem e o filtro de cada aba ao trocar.
      body: IndexedStack(
        index: _tab,
        children: const [ExerciseListView(), RecordsView(), ProfileView()],
      ),
      bottomNavigationBar: DsNavigationBar(
        items: HomeShell.tabs,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
      ),
    );
  }
}
