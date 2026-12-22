import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';

/// A titled surface that groups one piece of information.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: context.textTheme.titleLarge),
          ),
          if (subtitle != null)
            Text(
              subtitle,
              style: context.textTheme.bodyMedium
                  ?.copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
