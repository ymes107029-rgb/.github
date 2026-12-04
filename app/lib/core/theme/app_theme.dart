import 'package:material_ui/material_ui.dart';

/// Soft, calming multi-colour palette (plan section 7.1).
abstract final class AppColors {
  static const mint = Color(0xFF7CC6B6);
  static const peach = Color(0xFFF4B393);
  static const lavender = Color(0xFFB6A8E0);
  static const sky = Color(0xFF8EC5E8);
  static const butter = Color(0xFFF2D58A);
  static const rose = Color(0xFFE9A6B8);
  static const sage = Color(0xFFA7C4A0);

  /// One accent per learning domain, in the order of [LearningDomain].
  static const domain = [mint, peach, sky, butter, lavender, rose, sage];
}

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.mint,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
