import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../exercise_list/exercise_list_view.dart';
import 'login_view.dart';

/// Primeira tela do app: login se não houver sessão, senão a lista.
///
/// A lista é criada por usuário ([ValueKey] do id), então trocar de conta
/// sempre cria um ViewModel novo, sem dados da conta anterior.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthSession>().user;
    if (user == null) return LoginView.create();
    return KeyedSubtree(
      key: ValueKey(user.id),
      child: ExerciseListView.create(),
    );
  }
}
