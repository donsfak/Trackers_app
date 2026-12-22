import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/utils.dart';

/// Selects one category. A null [category] stands for all of them.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onSelected,
  });

  final TaskCategories? category;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final category = this.category;
    return ChoiceChip(
      avatar: category == null
          ? null
          : Icon(
              category.icon,
              size: AppIconSize.sm,
              color: isSelected
                  ? context.colorScheme.onPrimary
                  : context.appColors.category(category),
            ),
      label: Text(category?.label ?? 'All'),
      selected: isSelected,
      onSelected: (_) => onSelected(),
    );
  }
}
