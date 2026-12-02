import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../exercise_list/exercise_list_viewmodel.dart';
import '../shared/exercise_form_dialog.dart';

/// Aba "Perfil": dados da conta, resumo do diário e saída.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthSession>().user;
    final vm = context.watch<ExerciseListViewModel>();
    final c = context.ds;
    if (user == null) return const SizedBox.shrink();
    final group = vm.mostTrainedGroup;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(DsSpacing.screenGutter),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: c.accentSoft,
                foregroundColor: c.accent,
                child: Text(
                  user.initials,
                  style: DsTypography.title.copyWith(color: c.accent),
                ),
              ),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: DsTypography.headline.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      user.email,
                      style: DsTypography.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.lg),
          DsCard(
            leading: Icon(Icons.insights_outlined, color: c.accent),
            title: 'Seu diário',
            subtitle: 'Resumo do que está salvo no servidor',
            child: Wrap(
              spacing: DsSpacing.xs,
              runSpacing: DsSpacing.xs,
              children: [
                DsStatusPill(
                  label:
                      '${vm.summaries.length} '
                      '${vm.summaries.length == 1 ? 'exercício' : 'exercícios'}',
                  tone: c.accent,
                  icon: Icons.list_alt,
                ),
                DsStatusPill(
                  label:
                      '${vm.totalLogs} '
                      '${vm.totalLogs == 1 ? 'treino' : 'treinos'}',
                  tone: c.highlight,
                  icon: Icons.event_available,
                ),
                if (group != null)
                  DsStatusPill(
                    label: 'Mais treinado: ${group.label}',
                    tone: c.success,
                    icon: Icons.local_fire_department_outlined,
                  ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.sm),
          DsCard(
            leading: Icon(Icons.palette_outlined, color: c.accent),
            title: 'Aparência',
            subtitle:
                'Design System Ponto — o tema claro ou escuro segue o '
                'celular.',
            child: DsStatusPill(
              label: Theme.of(context).brightness == Brightness.dark
                  ? 'Tema escuro'
                  : 'Tema claro',
              tone: c.accent,
              icon: Theme.of(context).brightness == Brightness.dark
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
          ),
          const SizedBox(height: DsSpacing.xl),
          DsButtonFactory.secondary(
            label: 'Sair da conta',
            icon: Icons.logout,
            onPressed: () => _logout(context),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final session = context.read<AuthSession>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sair da conta?',
      message: 'Você vai precisar entrar de novo para ver seus treinos.',
      confirmLabel: 'Sair',
    );
    if (confirmed) await session.logout();
  }
}
