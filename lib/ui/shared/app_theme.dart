import 'package:flutter/material.dart';

/// Tema do app (Material 3, cor semente laranja "energia").
abstract final class AppTheme {
  static const Color seed = Color(0xFFFF6B2C);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}

/// Cores de tendência (alta/queda) que funcionam nos dois temas.
abstract final class TrendColors {
  static Color up(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF6FD98C)
      : const Color(0xFF1E8E3E);

  static Color down(BuildContext context) =>
      Theme.of(context).colorScheme.error;
}
