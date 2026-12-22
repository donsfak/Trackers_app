import 'package:flutter/material.dart';
import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/utils.dart';

/// A calendar heatmap of completed tasks. Tapping a day tells its count.
class ActivityHeatmap extends StatelessWidget {
  const ActivityHeatmap({
    super.key,
    required this.startDate,
    required this.datasets,
  });

  final DateTime startDate;
  final Map<DateTime, int> datasets;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final appColors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          HeatMap(
            startDate: startDate,
            endDate: DateTime.now(),
            datasets: datasets,
            colorMode: ColorMode.color,
            showColorTip: false,
            // Scrolls, and opens on the current week rather than on January.
            scrollable: true,
            colorsets: {
              for (final (i, color) in appColors.heatmap.indexed) i + 1: color,
            },
            defaultColor: appColors.heatmapEmpty,
            textColor: colors.onSurfaceVariant,
            size: AppIconSize.lg,
            fontSize: context.textTheme.bodySmall?.fontSize,
            onClick: (date) {
              final count = datasets[date] ?? 0;
              AppAlert.showMessage(
                context,
                '${count == 1 ? '1 task' : '$count tasks'} completed on '
                '${Helpers.dateToString(date)}',
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _Legend(steps: appColors.heatmap),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.steps});

  final List<Color> steps;

  @override
  Widget build(BuildContext context) {
    final style = context.textTheme.bodySmall
        ?.copyWith(color: context.colorScheme.onSurfaceVariant);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Less', style: style),
        const SizedBox(width: AppSpacing.xs),
        for (final color in steps)
          Container(
            width: AppIconSize.sm,
            height: AppIconSize.sm,
            margin: const EdgeInsets.only(right: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppSpacing.xxs),
            ),
          ),
        const SizedBox(width: AppSpacing.xxs),
        Text('More', style: style),
      ],
    );
  }
}
