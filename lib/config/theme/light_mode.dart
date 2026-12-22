import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'base_theme.dart';

const _background = Color(0xFFF3F4F6);

final ThemeData lightMode = buildTheme(
  background: _background,
  appColors: AppColors.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF4F46E5),
    brightness: Brightness.light,
    primary: const Color(0xFF4F46E5),
    onPrimary: const Color(0xFFFFFFFF),
    secondary: const Color(0xFF0EA5E9),
    surface: _background,
    surfaceContainer: const Color(0xFFFFFFFF),
    surfaceContainerHigh: const Color(0xFFE5E7EB),
    surfaceContainerHighest: const Color(0xFFD1D5DB),
    onSurface: const Color(0xFF111827),
    onSurfaceVariant: const Color(0xFF4B5563),
    outlineVariant: const Color(0xFFE5E7EB),
    error: const Color(0xFFDC2626),
    onError: const Color(0xFFFFFFFF),
  ),
);
