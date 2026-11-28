import 'package:flutter/material.dart';

/// Faixa de erro exibida acima de um conteúdo que já está na tela
/// (ex.: falha ao recarregar do servidor).
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.cloud_off, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
          ],
        ),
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
