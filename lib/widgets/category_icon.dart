import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/utils.dart';

/// A category's icon on a tint of its own colour.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.category});

  final TaskCategories category;

  @override
  Widget build(BuildContext context) {
    final color = context.appColors.category(category);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
      ),
      child: Icon(
        category.icon,
        size: AppIconSize.md,
        color: color,
        semanticLabel: category.label,
      ),
    );
  }
}
