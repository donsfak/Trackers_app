import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/activity_stats.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/activity_heatmap.dart';
import 'package:trackers_app/widgets/app_card.dart';
import 'package:trackers_app/widgets/category_icon.dart';
import 'package:trackers_app/widgets/empty_state.dart';

/// The activity tab: the week in one sentence, then the details.
class ActivityView extends ConsumerWidget {
  const ActivityView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats =
        ActivityStats(ref.watch(taskProvider).tasks, now: clock.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.fabClearance,
      ),
      children: [
        Text('Activity', style: context.textTheme.displaySmall),
        const SizedBox(height: AppSpacing.lg),
        if (stats.isEmpty)
          const EmptyState(
            icon: Icons.bar_chart,
            message: 'Complete a task to see your activity here.',
          )
        else ...[
          AppCard(
            title: '${_tasks(stats.thisWeek)} done this week',
            subtitle: _comparison(stats),
            // Seven columns share the width: their labels can only grow so much.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: _WeekBars(counts: stats.week, today: stats.today),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            title: 'Active ${stats.activeDays} of the last 7 days',
            subtitle: stats.activeWeeks > 1
                ? '${stats.activeWeeks} active weeks in a row'
                : null,
            child: ActivityHeatmap(stats: stats),
          ),
          if (stats.categories.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              title: 'Last 30 days',
              subtitle: 'Tasks done out of those planned',
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  for (final entry in stats.categories) _CategoryBar(entry),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  static String _tasks(int count) => count == 1 ? '1 task' : '$count tasks';

  // States the difference without judging it.
  static String _comparison(ActivityStats stats) {
    final difference = stats.thisWeek - stats.lastWeekSoFar;
    if (difference == 0) return 'Same as at this point last week';
    return '${difference.abs()} ${difference > 0 ? 'more' : 'fewer'} than at '
        'this point last week';
  }
}

/// Tasks completed per day of the week. One bar a day, its value above.
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.counts, required this.today});

  static const _height = 72.0;
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final List<int> counts;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final text = context.textTheme;
    final max = counts.reduce((a, b) => a > b ? a : b);

    return Semantics(
      label: [
        for (var i = 0; i < 7; i++) '${_days[i]}: ${counts[i]}',
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (counts[i] > 0)
                    Text('${counts[i]}', style: text.labelSmall),
                  const SizedBox(height: AppSpacing.xxs),
                  Container(
                    width: AppIconSize.lg,
                    height: counts[i] == 0 ? 2 : _height * counts[i] / max,
                    decoration: BoxDecoration(
                      color: counts[i] == 0
                          ? colors.outlineVariant
                          : context.appColors.accent,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppSpacing.xxs),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    _days[i],
                    style: i + 1 == today.weekday
                        ? text.labelSmall?.copyWith(fontWeight: FontWeight.w700)
                        : text.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar(this.entry);

  final CategoryProgress entry;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        children: [
          ExcludeSemantics(child: CategoryIcon(category: entry.category)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.category.label,
                        style: context.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      '${entry.done}/${entry.planned}',
                      semanticsLabel:
                          '${entry.done} done out of ${entry.planned}',
                      style: context.textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: entry.done / entry.planned,
                    minHeight: AppSpacing.xs,
                    borderRadius: BorderRadius.circular(AppSpacing.xxs),
                    backgroundColor: context.colorScheme.surfaceContainerHigh,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
