import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/app_badge.dart';
import 'package:trackers_app/widgets/category_icon.dart';

/// One task in a list. The only way a task is drawn as a row.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onToggle,
    this.isOverdue = false,
  });

  final Task task;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  /// Shows the day the task was planned for in place of its time.
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final done = task.isCompleted;
    final time = isOverdue
        ? AppBadge(
            label: Helpers.dateToString(task.date, showYear: false),
            icon: Icons.event_busy,
            foregroundColor: colors.error,
            backgroundColor: colors.surfaceContainer,
          )
        : task.time.isEmpty
            ? null
            : AppBadge(label: task.time, icon: Icons.access_time);
    // With large text, the time goes under the title to leave it the width.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.2;

    return Material(
      color: colors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xxs,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              CategoryIcon(category: task.category),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.titleMedium?.copyWith(
                        color: done ? colors.onSurfaceVariant : null,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (task.note.isNotEmpty)
                      Text(
                        task.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    if (time != null && stacked) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      time,
                    ],
                  ],
                ),
              ),
              if (time != null && !stacked) ...[
                const SizedBox(width: AppSpacing.xs),
                time,
              ],
              IconButton(
                tooltip: done ? 'Mark as not done' : 'Mark as done',
                onPressed: onToggle,
                icon: Icon(
                  done ? Icons.check_circle : Icons.circle_outlined,
                  color: done
                      ? context.appColors.success
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
