import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import 'login_viewmodel.dart';

/// Tela de login.
class LoginView extends StatelessWidget {
  const LoginView({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => LoginViewModel(context.read<AuthSession>()),
    child: const LoginView(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Icon(
                        Icons.fitness_center,
                        size: 44,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Diário de Treinos',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Entre para registrar seus treinos e acompanhar sua evolução.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (vm.info != null)
                    _MessageBox(
                      icon: Icons.info_outline,
                      message: vm.info!,
                      background: scheme.secondaryContainer,
                      foreground: scheme.onSecondaryContainer,
                    ),
                  if (vm.error != null)
                    _MessageBox(
                      icon: Icons.error_outline,
                      message: vm.error!,
                      background: scheme.errorContainer,
                      foreground: scheme.onErrorContainer,
                    ),
                  AutofillGroup(
                    child: Column(
                      children: [
                        TextField(
                          key: const ValueKey('login-user'),
                          enabled: !vm.isLoading,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.none,
                          autofillHints: const [
                            AutofillHints.username,
                            AutofillHints.email,
                          ],
                          decoration: InputDecoration(
                            labelText: 'Usuário ou e-mail',
                            prefixIcon: const Icon(Icons.person_outline),
                            errorText: vm.loginError,
                          ),
                          onChanged: vm.setLogin,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const ValueKey('login-password'),
                          enabled: !vm.isLoading,
                          obscureText: !vm.passwordVisible,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          decoration: InputDecoration(
                            labelText: 'Senha',
                            prefixIcon: const Icon(Icons.lock_outline),
                            errorText: vm.passwordError,
                            suffixIcon: IconButton(
                              tooltip: vm.passwordVisible
                                  ? 'Ocultar senha'
                                  : 'Mostrar senha',
                              onPressed: vm.togglePasswordVisibility,
                              icon: Icon(
                                vm.passwordVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          onChanged: vm.setPassword,
                          onSubmitted: (_) => _submit(context, vm),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: vm.isLoading ? null : () => _submit(context, vm),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: vm.isLoading
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text('Entrar'),
                  ),
                  const SizedBox(height: 28),
                  const _DemoAccounts(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(BuildContext context, LoginViewModel vm) async {
    FocusScope.of(context).unfocus();
    if (await vm.submit()) TextInput.finishAutofillContext();
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({
    required this.icon,
    required this.message,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String message;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: foreground)),
          ),
        ],
      ),
    );
  }
}

/// Lembrete das contas que o servidor mock aceita.
class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Contas de teste do servidor mock',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              'murillo · 123456 (com histórico)\n'
              'admin · 123456 (sem dados)',
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}
