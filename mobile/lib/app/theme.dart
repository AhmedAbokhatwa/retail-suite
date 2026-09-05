import 'package:flutter/material.dart';

/// One place for the app's look — swap the seed color / typography here
/// rather than scattering styling across screens.
class AppTheme {
  AppTheme._();

  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E6B4F)),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      );

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E6B4F),
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      );
}
