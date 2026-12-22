import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/activity_stats.dart';
import 'package:trackers_app/utils/utils.dart';

/// Completed tasks per day over the last 12 months: one column a week, from
/// Monday. Tapping a day tells its count under the grid.
class ActivityHeatmap extends StatefulWidget {
  const ActivityHeatmap({super.key, required this.stats});

  final ActivityStats stats;

  /// The step of the colour scale for [count] tasks, or null for none.
  static int? step(int count) => switch (count) {
        0 => null,
        1 => 0,
        <= 3 => 1,
        <= 5 => 2,
        _ => 3,
      };

  @override
  State<ActivityHeatmap> createState() => _ActivityHeatmapState();
}

class _ActivityHeatmapState extends State<ActivityHeatmap> {
  static const _weeks = 53;
  static const _cell = AppIconSize.lg;
  static const _gap = AppSpacing.xxs;
  static const _monthHeight = AppIconSize.lg;

  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final muted = context.textTheme.bodySmall
        ?.copyWith(color: context.colorScheme.onSurfaceVariant);
    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The grid has a fixed step: its labels can only grow so much.
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: SizedBox(
            height: _monthHeight + 7 * (_cell + _gap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: _monthHeight),
                      for (final day in ['Mon', '', 'Wed', '', 'Fri', '', ''])
                        SizedBox(
                          height: _cell + _gap,
                          child: Text(day, style: muted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    // Opens on the current week.
                    reverse: true,
                    itemCount: _weeks,
                    itemExtent: _cell + _gap,
                    itemBuilder: (_, weeksAgo) => _buildWeek(weeksAgo, muted),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          liveRegion: true,
          child: Text(
            selected == null
                ? 'Tap a day to see its count'
                : '${Helpers.dateToString(selected)}: '
                    '${_count(widget.stats.on(selected))}',
            style: context.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        _Legend(style: muted),
      ],
    );
  }

  static String _count(int count) =>
      count == 1 ? '1 task done' : '$count tasks done';

  Widget _buildWeek(int weeksAgo, TextStyle? labelStyle) {
    final monday = widget.stats.monday(weeksAgo);
    final sunday = DateUtils.addDaysToDate(monday, 6);
    final startsMonth = sunday.day <= 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _monthHeight,
          width: _cell,
          child: startsMonth
              ? OverflowBox(
                  maxWidth: _cell * 2,
                  alignment: Alignment.topLeft,
                  child: Text(
                    DateFormat.MMM().format(sunday),
                    style: labelStyle,
                  ),
                )
              : null,
        ),
        for (var i = 0; i < 7; i++)
          _buildDay(DateUtils.addDaysToDate(monday, i)),
      ],
    );
  }

  Widget _buildDay(DateTime day) {
    if (day.isAfter(widget.stats.today)) {
      return const SizedBox(height: _cell + _gap);
    }
    final colors = context.colorScheme;
    final count = widget.stats.on(day);
    final step = ActivityHeatmap.step(count);
    final border = day == _selected
        ? Border.all(color: colors.onSurface, width: 2)
        : day == widget.stats.today
            ? Border.all(color: context.appColors.accent, width: 2)
            : step == null
                ? Border.all(color: colors.outlineVariant)
                : null;

    return Semantics(
      button: true,
      label: '${Helpers.dateToString(day)}: ${_count(count)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selected = day),
        child: Padding(
          padding: const EdgeInsets.only(right: _gap, bottom: _gap),
          child: Container(
            width: _cell,
            height: _cell,
            decoration: BoxDecoration(
              color: step == null ? null : context.appColors.heatmap[step],
              borderRadius: BorderRadius.circular(AppSpacing.xxs),
              border: border,
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.xxs,
      children: [
        Text('Less', style: style),
        for (final color in [null, ...context.appColors.heatmap])
          Container(
            width: AppIconSize.sm,
            height: AppIconSize.sm,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppSpacing.xxs),
              border: color == null
                  ? Border.all(color: context.colorScheme.outlineVariant)
                  : null,
            ),
          ),
        Text('More', style: style),
      ],
    );
  }
}
