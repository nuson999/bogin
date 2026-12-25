import 'package:material_ui/material_ui.dart';

import 'content.dart';

/// Glazed-tile blues on white. The strong colours are kept for grammar roles.
abstract final class Tones {
  static const paper = Color(0xFFF4F7F9);
  static const surface = Colors.white;
  static const ink = Color(0xFF17222E);
  static const muted = Color(0xFF566573);
  static const line = Color(0xFFD9E1E7);
  static const primary = Color(0xFF0B6477);
  static const right = Color(0xFF1E7145);
  static const wrong = Color(0xFFB3261E);
}

extension RoleTone on Role {
  Color get color => switch (this) {
    Role.copula => const Color(0xFFAD2E4B),
    Role.topic => const Color(0xFF2456B8),
    Role.question => const Color(0xFF8A5300),
    Role.subject => const Color(0xFF6B3FA0),
    Role.object => const Color(0xFF2B6E1F),
    Role.place => const Color(0xFF00707A),
    Role.tense => const Color(0xFFC2410C),
    Role.negation => const Color(0xFF5F5F00),
    Role.join => const Color(0xFF9C2C86),
    Role.wish => const Color(0xFF1F4E9E),
    Role.request => const Color(0xFF7A3B12),
    Role.counter => const Color(0xFF475569),
  };
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Tones.primary).copyWith(
    primary: Tones.primary,
    surface: Tones.surface,
    onSurface: Tones.ink,
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  const buttonText = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Tones.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: Tones.paper,
      foregroundColor: Tones.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 26,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.35,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        height: 1.4,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(fontSize: 17, height: 1.5),
      bodyMedium: TextStyle(fontSize: 15, height: 1.5),
    ).apply(bodyColor: Tones.ink, displayColor: Tones.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: shape,
        side: const BorderSide(color: Tones.line, width: 1.5),
        foregroundColor: Tones.ink,
        backgroundColor: Tones.surface,
        textStyle: buttonText,
      ),
    ),
  );
}
