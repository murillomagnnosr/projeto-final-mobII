import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';

/// Cartão de destaque com gradiente nas cores do DS Ponto (maré → maré
/// profunda). Texto e ícones dentro dele devem usar [HeroBanner.onColor].
class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Cor de texto/ícone sobre o gradiente (contraste nos dois temas).
  static const Color onColor = DsColors.white;

  /// Fundo translúcido para pílulas e botões sobre o gradiente.
  static Color glass([double alpha = 0.18]) =>
      DsColors.white.withValues(alpha: alpha);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding ?? const EdgeInsets.all(DsSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DsRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF0B5F58), DsColors.tideDeep]
              : const [DsColors.tideDeep, DsColors.tide],
        ),
        boxShadow: [
          BoxShadow(
            color: DsColors.tideDeep.withValues(alpha: dark ? 0.0 : 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: onColor),
        child: IconTheme.merge(
          data: const IconThemeData(color: onColor),
          child: child,
        ),
      ),
    );
  }
}

/// Pílula translúcida para usar sobre o [HeroBanner].
class HeroPill extends StatelessWidget {
  const HeroPill({super.key, required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: DsSpacing.sm,
      vertical: DsSpacing.xxs + 2,
    ),
    decoration: BoxDecoration(
      color: HeroBanner.glass(),
      borderRadius: BorderRadius.circular(DsRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: DsSizes.iconSm, color: HeroBanner.onColor),
          const SizedBox(width: DsSpacing.xxs),
        ],
        Text(
          label,
          style: DsTypography.caption.copyWith(color: HeroBanner.onColor),
        ),
      ],
    ),
  );
}
