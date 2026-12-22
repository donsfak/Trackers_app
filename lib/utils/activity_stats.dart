import 'package:flutter/material.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/utils/task_categories.dart';

typedef CategoryProgress = ({TaskCategories category, int done, int planned});

/// What the activity tab says about the tasks, as of a given day.
class ActivityStats {
  ActivityStats(List<Task> tasks, {required DateTime now})
      : today = DateUtils.dateOnly(now),
        _tasks = tasks {
    for (final task in tasks.where((task) => task.isCompleted)) {
      // Before completion was recorded, the planned day is the best guess.
      final day = DateUtils.dateOnly(task.completedAt ?? task.date);
      _counts.update(day, (count) => count + 1, ifAbsent: () => 1);
    }
  }

  final DateTime today;
  final List<Task> _tasks;
  final Map<DateTime, int> _counts = {};

  bool get isEmpty => _counts.isEmpty;

  /// Tasks completed on [day].
  int on(DateTime day) => _counts[DateUtils.dateOnly(day)] ?? 0;

  /// The Monday of the week that is [weeksAgo] before this one.
  DateTime monday([int weeksAgo = 0]) =>
      DateUtils.addDaysToDate(today, 1 - today.weekday - 7 * weeksAgo);

  /// Tasks completed on each day of this week, from Monday.
  late final List<int> week = [
    for (var i = 0; i < 7; i++) on(DateUtils.addDaysToDate(monday(), i)),
  ];

  late final int thisWeek = _sum(monday(), today.weekday);

  /// Last week's total at the same point of the week, to compare like with
  /// like.
  late final int lastWeekSoFar = _sum(monday(1), today.weekday);

  /// Days with a completed task among the last seven, today included.
  late final int activeDays = [
    for (var i = 0; i < 7; i++) on(DateUtils.addDaysToDate(today, -i)),
  ].where((count) => count > 0).length;

  /// Consecutive weeks with a completed task. The current week can only add to
  /// it: it is not over yet.
  late final int activeWeeks = () {
    var weeks = thisWeek > 0 ? 1 : 0;
    for (var ago = 1; _sum(monday(ago), 7) > 0; ago++) {
      weeks++;
    }
    return weeks;
  }();

  /// Tasks planned over the last 30 days, by category, the largest first.
  late final List<CategoryProgress> categories = () {
    final from = DateUtils.addDaysToDate(today, -29);
    final recent = _tasks
        .where((task) => !task.date.isBefore(from) && !task.date.isAfter(today))
        .toList();
    final result = <CategoryProgress>[
      for (final category in TaskCategories.values)
        (
          category: category,
          done: recent
              .where((t) => t.category == category && t.isCompleted)
              .length,
          planned: recent.where((t) => t.category == category).length,
        ),
    ]..removeWhere((entry) => entry.planned == 0);
    return result..sort((a, b) => b.planned.compareTo(a.planned));
  }();

  int _sum(DateTime from, int days) {
    var sum = 0;
    for (var i = 0; i < days; i++) {
      sum += on(DateUtils.addDaysToDate(from, i));
    }
    return sum;
  }
}
