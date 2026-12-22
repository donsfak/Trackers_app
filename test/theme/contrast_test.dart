import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/utils/task_categories.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, theme) in [('light', lightMode), ('dark', darkMode)]) {
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;

    test('$name: text pairs reach 4.5:1 (WCAG AA)', () {
      final page = theme.scaffoldBackgroundColor;
      final pairs = <String, (Color, Color)>{
        'text on page': (scheme.onSurface, page),
        'text on card': (scheme.onSurface, scheme.surfaceContainer),
        'muted on page': (scheme.onSurfaceVariant, page),
        'muted on card': (scheme.onSurfaceVariant, scheme.surfaceContainer),
        'muted on badge': (
          scheme.onSurfaceVariant,
          scheme.surfaceContainerHigh
        ),
        'chip label': (scheme.onSurface, scheme.surfaceContainerHigh),
        'primary fill': (scheme.onPrimary, scheme.primary),
        'error fill': (scheme.onError, scheme.error),
        'error on dialog': (scheme.error, scheme.surfaceContainer),
        'accent on page': (colors.accent, page),
        'accent on card': (colors.accent, scheme.surfaceContainer),
        'hero start': (colors.onHeroMuted, colors.heroStart),
        'hero end': (colors.onHeroMuted, colors.heroEnd),
        'hero badge': (colors.heroStart, colors.onHero),
      };
      for (final MapEntry(:key, value: (fg, bg)) in pairs.entries) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: key);
      }
    });

    test('$name: icons reach 3:1 on every surface they sit on', () {
      final card = scheme.surfaceContainer;
      expect(contrast(colors.success, card), greaterThanOrEqualTo(3));
      for (final step in colors.heatmap) {
        expect(contrast(step, card), greaterThanOrEqualTo(3));
      }
      for (final category in TaskCategories.values) {
        final color = colors.category(category);
        final tint = Color.alphaBlend(color.withValues(alpha: 0.16), card);
        for (final bg in [tint, scheme.surfaceContainerHigh]) {
          expect(contrast(color, bg), greaterThanOrEqualTo(3),
              reason: category.name);
        }
      }
    });
  }
}
