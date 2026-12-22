import 'package:flutter/material.dart';
import 'package:trackers_app/utils/task_categories.dart';

/// Semantic colours that Material's [ColorScheme] has no role for.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.accent,
    required this.success,
    required this.heroStart,
    required this.heroEnd,
    required this.onHero,
    required this.onHeroMuted,
    required this.heatmapEmpty,
    required this.heatmap,
    required this.categories,
  });

  /// The brand colour when it is a foreground (icon, link, selected tab).
  /// `ColorScheme.primary` is for fills: it is too dark to read on dark
  /// surfaces.
  final Color accent;
  final Color success;
  final Color heroStart;
  final Color heroEnd;
  final Color onHero;
  final Color onHeroMuted;
  final Color heatmapEmpty;

  /// Five steps, from the least to the most active day.
  final List<Color> heatmap;
  final Map<TaskCategories, Color> categories;

  Color category(TaskCategories category) => categories[category]!;

  static const light = AppColors(
    accent: Color(0xFF4F46E5),
    success: Color(0xFF15803D),
    heroStart: Color(0xFF311B92),
    heroEnd: Color(0xFF512DA8),
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFD1C4E9),
    heatmapEmpty: Color(0xFFE5E7EB),
    heatmap: [
      Color(0xFFC8E6C9),
      Color(0xFFA5D6A7),
      Color(0xFF66BB6A),
      Color(0xFF43A047),
      Color(0xFF2E7D32),
    ],
    categories: {
      TaskCategories.education: Color(0xFF1D4ED8),
      TaskCategories.health: Color(0xFFDC2626),
      TaskCategories.shopping: Color(0xFFB45309),
      TaskCategories.travel: Color(0xFF7E22CE),
      TaskCategories.home: Color(0xFF4B5563),
      TaskCategories.social: Color(0xFF854D0E),
      TaskCategories.personal: Color(0xFF0369A1),
      TaskCategories.work: Color(0xFF15803D),
      TaskCategories.sport: Color(0xFFC2410C),
    },
  );

  static const dark = AppColors(
    accent: Color(0xFFA594FF),
    success: Color(0xFF4ADE80),
    heroStart: Color(0xFF311B92),
    heroEnd: Color(0xFF512DA8),
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFD1C4E9),
    heatmapEmpty: Color(0xFF2C2C2C),
    heatmap: [
      Color(0xFF14532D),
      Color(0xFF166534),
      Color(0xFF15803D),
      Color(0xFF22C55E),
      Color(0xFF86EFAC),
    ],
    categories: {
      TaskCategories.education: Color(0xFF60A5FA),
      TaskCategories.health: Color(0xFFF87171),
      TaskCategories.shopping: Color(0xFFFFB74D),
      TaskCategories.travel: Color(0xFFC084FC),
      TaskCategories.home: Color(0xFFBDBDBD),
      TaskCategories.social: Color(0xFFFDE047),
      TaskCategories.personal: Color(0xFF38BDF8),
      TaskCategories.work: Color(0xFF4ADE80),
      TaskCategories.sport: Color(0xFFFF8A65),
    },
  );

  @override
  AppColors copyWith({
    Color? accent,
    Color? success,
    Color? heroStart,
    Color? heroEnd,
    Color? onHero,
    Color? onHeroMuted,
    Color? heatmapEmpty,
    List<Color>? heatmap,
    Map<TaskCategories, Color>? categories,
  }) {
    return AppColors(
      accent: accent ?? this.accent,
      success: success ?? this.success,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      onHero: onHero ?? this.onHero,
      onHeroMuted: onHeroMuted ?? this.onHeroMuted,
      heatmapEmpty: heatmapEmpty ?? this.heatmapEmpty,
      heatmap: heatmap ?? this.heatmap,
      categories: categories ?? this.categories,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      heatmapEmpty: Color.lerp(heatmapEmpty, other.heatmapEmpty, t)!,
      heatmap: [
        for (var i = 0; i < heatmap.length; i++)
          Color.lerp(heatmap[i], other.heatmap[i], t)!,
      ],
      categories: {
        for (final c in TaskCategories.values)
          c: Color.lerp(category(c), other.category(c), t)!,
      },
    );
  }
}
