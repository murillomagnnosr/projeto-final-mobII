import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../shared/exercise_form_dialog.dart';
import 'app_navigation.dart';

/// Botão "Voltar" (seta à esquerda da AppBar) das telas internas.
class NavBackButton extends StatelessWidget {
  const NavBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voltar',
    icon: const Icon(Icons.arrow_back),
    onPressed: () => Navigator.of(context).maybePop(),
  );
}

/// Botão "Voltar" das abas Recordes e Perfil: leva para a aba visitada antes
/// (ou para Treinos). O botão ◁ do Android faz o mesmo (ver `HomeShell`).
class TabBackButton extends StatelessWidget {
  const TabBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voltar',
    icon: const Icon(Icons.arrow_back),
    onPressed: () => context.read<AppNavigation>().backTab(),
  );
}

/// Botões "Início" e "Sair" da AppBar, iguais em todas as telas logadas.
class NavActions extends StatelessWidget {
  const NavActions({super.key, this.showHome = true, this.showLogout = true});

  /// Esconda na própria aba Treinos, onde "Início" não leva a lugar nenhum.
  final bool showHome;
  final bool showLogout;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHome)
          IconButton(
            tooltip: 'Início',
            icon: Icon(Icons.home_outlined, color: c.accent),
            onPressed: () => context.read<AppNavigation>().goHome(),
          ),
        if (showLogout)
          IconButton(
            tooltip: 'Sair',
            icon: Icon(Icons.logout, color: c.textSecondary),
            onPressed: () => confirmLogout(context),
          ),
        const SizedBox(width: DsSpacing.xxs),
      ],
    );
  }
}

/// Pergunta antes de encerrar a sessão; ao sair, o app volta ao login.
Future<void> confirmLogout(BuildContext context) async {
  final session = context.read<AuthSession>();
  final confirmed = await showConfirmDialog(
    context,
    title: 'Sair da conta?',
    message: 'Você vai precisar entrar de novo para ver seus treinos.',
    confirmLabel: 'Sair',
  );
  if (confirmed) await session.logout();
}
