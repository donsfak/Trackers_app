import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';
import 'package:trackers_app/widgets/app_badge.dart';

/// Titles a section, with the number of tasks in it when [count] is given.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Row(
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(title, style: context.textTheme.titleLarge),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: AppSpacing.xs),
          AppBadge(label: count == 1 ? '1 task' : '$count tasks'),
        ],
      ],
    );
  }
}
