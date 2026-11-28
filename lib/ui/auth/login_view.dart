import 'package:design_system_ponto/design_system.dart';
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
    final c = context.ds;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              DsSpacing.lg,
              DsSpacing.xl,
              DsSpacing.lg,
              DsSpacing.lg,
            ),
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
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(DsRadius.lg),
                      ),
                      child: Icon(
                        Icons.fitness_center,
                        size: 44,
                        color: c.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  Text(
                    'Diário de Treinos',
                    textAlign: TextAlign.center,
                    style: DsTypography.display.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: DsSpacing.xs),
                  Text(
                    'Entre para registrar seus treinos e acompanhar sua evolução.',
                    textAlign: TextAlign.center,
                    style: DsTypography.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: DsSpacing.xl),
                  if (vm.info != null)
                    _MessageBox(
                      icon: Icons.info_outline,
                      message: vm.info!,
                      tone: c.accent,
                    ),
                  if (vm.error != null)
                    _MessageBox(
                      icon: Icons.error_outline,
                      message: vm.error!,
                      tone: c.danger,
                    ),
                  // Campos nativos com o tema do DS (o DsTextField não tem
                  // ícone de sufixo, envio pelo teclado nem estado desabilitado);
                  // o rótulo acima do campo segue o padrão visual do DsTextField.
                  AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Usuário ou e-mail'),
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
                          style: DsTypography.body.copyWith(
                            color: c.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Ex.: murillo',
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              size: DsSizes.iconMd,
                            ),
                            errorText: vm.loginError,
                          ),
                          onChanged: vm.setLogin,
                        ),
                        const SizedBox(height: DsSpacing.md),
                        const _FieldLabel('Senha'),
                        TextField(
                          key: const ValueKey('login-password'),
                          enabled: !vm.isLoading,
                          obscureText: !vm.passwordVisible,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          style: DsTypography.body.copyWith(
                            color: c.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Sua senha',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              size: DsSizes.iconMd,
                            ),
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
                                size: DsSizes.iconMd,
                              ),
                            ),
                          ),
                          onChanged: vm.setPassword,
                          onSubmitted: (_) => _submit(context, vm),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsButtonFactory.primary(
                    label: 'Entrar',
                    icon: Icons.login,
                    isLoading: vm.isLoading,
                    onPressed: () => _submit(context, vm),
                  ),
                  const SizedBox(height: DsSpacing.xl),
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

/// Rótulo acima do campo, no estilo do `DsTextField`.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DsSpacing.xs),
    child: Text(
      text,
      style: DsTypography.label.copyWith(color: context.ds.textPrimary),
    ),
  );
}

/// Aviso (sessão expirada) ou erro, na cor do papel semântico [tone].
class _MessageBox extends StatelessWidget {
  const _MessageBox({
    required this.icon,
    required this.message,
    required this.tone,
  });

  final IconData icon;
  final String message;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: DsSpacing.md),
      padding: const EdgeInsets.all(DsSpacing.sm),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DsRadius.md),
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tone, size: DsSizes.iconMd),
          const SizedBox(width: DsSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: DsTypography.bodySmall.copyWith(
                color: context.ds.textPrimary,
              ),
            ),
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
    final c = context.ds;
    return DsCard(
      leading: Icon(Icons.science_outlined, color: c.accent),
      title: 'Contas de teste do servidor mock',
      subtitle: 'Senha 123456 nas duas',
      child: Wrap(
        spacing: DsSpacing.xs,
        runSpacing: DsSpacing.xs,
        children: [
          DsStatusPill(
            label: 'murillo · com histórico',
            tone: c.accent,
            icon: Icons.person,
          ),
          DsStatusPill(
            label: 'admin · sem dados',
            tone: c.highlight,
            icon: Icons.admin_panel_settings_outlined,
          ),
        ],
      ),
    );
  }
}
