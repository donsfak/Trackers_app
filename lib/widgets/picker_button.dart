import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';

/// Shows a picked value and opens its picker.
class PickerButton extends StatelessWidget {
  const PickerButton({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
    this.onCleared,
    this.clearTooltip,
  });

  final IconData icon;
  final String label;

  /// What is being picked, for example "Change date".
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  /// Removes the value. Null when there is none, or when it is required.
  final VoidCallback? onCleared;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final button = Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: AppIconSize.sm,
          color: iconColor ?? context.appColors.accent,
        ),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.onSurface,
          side: BorderSide(color: colors.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
    if (onCleared == null) return button;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        IconButton(
          onPressed: onCleared,
          tooltip: clearTooltip,
          icon: const Icon(Icons.close, size: AppIconSize.md),
        ),
      ],
    );
  }
}
