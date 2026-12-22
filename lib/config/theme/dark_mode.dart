import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'base_theme.dart';

const _background = Color(0xFF000000);

final ThemeData darkMode = buildTheme(
  background: _background,
  appColors: AppColors.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6B4CF2),
    brightness: Brightness.dark,
    primary: const Color(0xFF6B4CF2),
    onPrimary: const Color(0xFFFFFFFF),
    secondary: const Color(0xFF00D1FF),
    surface: const Color(0xFF121212),
    surfaceContainer: const Color(0xFF1E1E1E),
    surfaceContainerHigh: const Color(0xFF2C2C2C),
    surfaceContainerHighest: const Color(0xFF3A3A3A),
    onSurface: const Color(0xFFFFFFFF),
    onSurfaceVariant: const Color(0xFFB0B0B0),
    outlineVariant: const Color(0xFF3A3A3A),
  ),
);
