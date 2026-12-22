/// Tokens that do not depend on the theme's brightness.
///
/// Colours live in `ColorScheme` and `AppColors`, type in `TextTheme`.
/// See docs/design-system.md before adding a value.
library;

/// Spacing scale, on a base of 4.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// Bottom space that keeps the last row clear of the FAB.
  static const double fabClearance = 80;
}

abstract final class AppRadius {
  /// Badges.
  static const double sm = 8;

  /// Compact controls, such as picker buttons.
  static const double md = 12;

  /// Cards, buttons and inputs.
  static const double lg = 16;

  /// Large surfaces: hero card, sheets, dialogs.
  static const double xl = 24;
}

abstract final class AppIconSize {
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 48;
}

abstract final class AppDurations {
  static const Duration scroll = Duration(milliseconds: 300);
  static const Duration snackBar = Duration(seconds: 2);

  /// Longer: there is an action to read and reach.
  static const Duration snackBarWithAction = Duration(seconds: 6);
}
