import 'package:material_ui/material_ui.dart';

ThemeData buildTheme() {
  final colors = ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E));
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );
  const background = Color(0xFFF6F8F7);

  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: rounded.copyWith(side: BorderSide(color: colors.outlineVariant)),
    ),
    // Same white as the text boxes, whose labels sit half outside them.
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: rounded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: rounded,
      ),
    ),
  );
}
