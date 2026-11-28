import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../shared/exercise_form_dialog.dart';

/// Avatar na AppBar com nome/e-mail do usuário e a opção "Sair".
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthSession>().user;
    if (user == null) return const SizedBox.shrink();
    final c = context.ds;
    return PopupMenuButton<String>(
      tooltip: 'Conta',
      onSelected: (_) => _logout(context),
      icon: CircleAvatar(
        radius: 16,
        backgroundColor: c.accent,
        foregroundColor: c.textOnAccent,
        child: Text(
          user.initials,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(user.name),
            subtitle: Text(user.email),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout),
            title: Text('Sair'),
          ),
        ),
      ],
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
