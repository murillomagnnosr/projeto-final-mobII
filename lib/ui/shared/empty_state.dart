import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

/// Mensagem centralizada para listas vazias ou erros (tokens do DS Ponto).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(DsRadius.lg),
              ),
              child: Icon(icon, size: 48, color: c.accent),
            ),
            const SizedBox(height: DsSpacing.lg),
            Text(
              title,
              style: DsTypography.title.copyWith(color: c.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DsSpacing.xs),
            Text(
              message,
              style: DsTypography.body.copyWith(color: c.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: DsSpacing.lg),
              Wrap(
                spacing: DsSpacing.sm,
                runSpacing: DsSpacing.sm,
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
