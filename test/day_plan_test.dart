import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/day_plan.dart';
import 'package:trackers_app/utils/utils.dart';

Task task(String title, String time, {int day = 10, bool done = false}) => Task(
      title: title,
      note: '',
      time: time,
      date: DateTime(2026, 5, day),
      category: TaskCategories.home,
      isCompleted: done,
    );

void main() {
  final now = DateTime(2026, 5, 10, 12, 30);
  List<String> titles(List<Task> tasks) => [for (final t in tasks) t.title];

  test('next is the first task whose time has not passed', () {
    final day = DayPlan.of([
      task('dinner', '7:00 PM'),
      task('run', '6:00 AM'),
      task('call', '1:00 PM'),
      task('someday', ''),
    ], now: now);
    expect(day.next?.title, 'call');
    expect(titles(day.others), ['run', 'dinner', 'someday']);
  });

  test('a task due this very minute is still next', () {
    expect(DayPlan.of([task('now', '12:30 PM')], now: now).next?.title, 'now');
  });

  test('no next when every time has passed or is missing', () {
    final day = DayPlan.of([task('run', '6:00 AM'), task('x', '')], now: now);
    expect(day.next, isNull);
    expect(titles(day.others), ['run', 'x']);
  });

  test('overdue is oldest first, without done or future tasks', () {
    final day = DayPlan.of([
      task('b', '', day: 9),
      task('a', '', day: 2),
      task('done', '', day: 1, done: true),
      task('later', '', day: 11),
    ], now: now);
    expect(titles(day.overdue), ['a', 'b']);
    expect(day.others, isEmpty);
  });
}
