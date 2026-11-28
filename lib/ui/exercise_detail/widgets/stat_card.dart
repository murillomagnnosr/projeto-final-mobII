import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

/// Cartão pequeno com um número de destaque (`DsCard` do DS Ponto).
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.ds;
    return DsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: DsSizes.iconMd, color: c.accent),
          const SizedBox(height: DsSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: DsTypography.title.copyWith(
                color: valueColor ?? c.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            style: DsTypography.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
