import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';
import 'package:trackers_app/widgets/app_badge.dart';

/// Titles a section, with the number of tasks in it when [count] is given.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.count,
    this.action,
  });

  final String title;
  final int? count;

  /// Acts on the whole section; placed at the end of the line.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: context.textTheme.titleLarge),
              ),
              if (count != null)
                AppBadge(label: count == 1 ? '1 task' : '$count tasks'),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}
