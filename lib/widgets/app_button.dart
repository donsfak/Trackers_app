import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';

enum AppButtonVariant { primary, secondary }

/// The app's labelled button. While [isLoading], it shows a spinner and
/// ignores taps.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final AppButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final onTap = isLoading ? null : onPressed;
    final leading = isLoading
        ? const SizedBox.square(
            dimension: AppIconSize.md,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : icon == null
            ? null
            : Icon(icon);
    final text = Text(label);

    return switch (variant) {
      AppButtonVariant.primary =>
        FilledButton.icon(onPressed: onTap, icon: leading, label: text),
      AppButtonVariant.secondary =>
        FilledButton.tonalIcon(onPressed: onTap, icon: leading, label: text),
    };
  }
}
