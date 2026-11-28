import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

/// Faixa de erro exibida acima de um conteúdo que já está na tela
/// (ex.: falha ao recarregar do servidor). Usa o papel `danger` do DS.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DsSpacing.md,
        DsSpacing.xs,
        DsSpacing.xs,
        DsSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: c.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DsRadius.md),
        border: Border.all(color: c.danger.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, color: c.danger, size: DsSizes.iconMd),
          const SizedBox(width: DsSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: DsTypography.bodySmall.copyWith(color: c.textPrimary),
            ),
          ),
          DsButtonFactory.ghost(label: 'Tentar de novo', onPressed: onRetry),
        ],
      ),
    );
  }
}

/// Barra de progresso fina para a AppBar enquanto algo carrega do servidor.
PreferredSizeWidget? loadingBar(bool visible) => visible
    ? const PreferredSize(
        preferredSize: Size.fromHeight(3),
        child: LinearProgressIndicator(minHeight: 3),
      )
    : null;
