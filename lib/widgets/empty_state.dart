import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';

/// Fills a region that has nothing to show, or that failed to load.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message})
      : _isError = false;

  const EmptyState.error({super.key, required this.message})
      : icon = Icons.error_outline,
        _isError = true;

  final IconData icon;
  final String message;
  final bool _isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: AppIconSize.xl,
              color: _isError ? colors.error : colors.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
