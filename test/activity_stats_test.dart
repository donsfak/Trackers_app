import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/activity_stats.dart';
import 'package:trackers_app/utils/utils.dart';

Task task(
  DateTime planned, {
  DateTime? completedAt,
  bool done = true,
  TaskCategories category = TaskCategories.work,
}) =>
    Task(
      title: '',
      note: '',
      time: '',
      date: planned,
      category: category,
      isCompleted: done,
      completedAt: completedAt,
    );

void main() {
  // A Wednesday.
  final now = DateTime(2026, 5, 13, 15);
  DateTime ago(int days) => DateTime(2026, 5, 13 - days);
  ActivityStats stats(List<Task> tasks) => ActivityStats(tasks, now: now);

  test('counts on the day of completion, or the planned day if unknown', () {
    final s = stats([
      task(ago(5), completedAt: DateTime(2026, 5, 12, 23, 59)),
      task(ago(3)),
      task(ago(1), done: false),
    ]);
    expect(s.on(ago(5)), 0);
    expect(s.on(ago(1)), 1);
    expect(s.on(ago(3)), 1);
  });

  test('compares with last week up to the same day', () {
    final s = stats([
      task(ago(0)), task(ago(2)), // This week: Wednesday, Monday.
      task(ago(9)), // Last Monday.
      task(ago(3)), task(ago(4)), // Last weekend: after the same point.
    ]);
    expect(s.week, [1, 0, 1, 0, 0, 0, 0]);
    expect(s.thisWeek, 2);
    expect(s.lastWeekSoFar, 1);
    expect(s.activeDays, 4);
  });

  test('an empty current week does not break the run of active weeks', () {
    expect(stats([task(ago(5)), task(ago(12))]).activeWeeks, 2);
    expect(stats([task(ago(0)), task(ago(5))]).activeWeeks, 2);
    expect(stats([task(ago(0)), task(ago(12))]).activeWeeks, 1);
  });

  test('categories cover the last 30 days, the largest first', () {
    final s = stats([
      task(ago(1)),
      task(ago(2), category: TaskCategories.sport),
      task(ago(29), category: TaskCategories.sport, done: false),
      task(ago(30), category: TaskCategories.travel),
      task(ago(-1), category: TaskCategories.home, done: false),
    ]);
    expect(s.categories, [
      (category: TaskCategories.sport, done: 1, planned: 2),
      (category: TaskCategories.work, done: 1, planned: 1),
    ]);
  });
}
