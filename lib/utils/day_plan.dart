import 'package:flutter/material.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/utils/helpers.dart';

/// The open tasks that matter today, each in one place only.
class DayPlan {
  const DayPlan._(this.overdue, this.next, this.others);

  /// Planned before today, oldest first.
  final List<Task> overdue;

  /// The first task of today whose time has not passed.
  final Task? next;

  /// The rest of today, by time.
  final List<Task> others;

  factory DayPlan.of(List<Task> tasks, {required DateTime now}) {
    final today = DateUtils.dateOnly(now);
    final open = tasks.where((task) => !task.isCompleted);

    final overdue = open.where((task) => task.date.isBefore(today)).toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : Helpers.compareByTime(a, b);
      });
    final others = open
        .where((task) => DateUtils.isSameDay(task.date, today))
        .toList()
      ..sort(Helpers.compareByTime);

    final nowMinutes = now.hour * 60 + now.minute;
    final index = others.indexWhere((task) {
      final time = Helpers.stringToTimeOfDay(task.time);
      return time != null && time.hour * 60 + time.minute >= nowMinutes;
    });
    final next = index == -1 ? null : others.removeAt(index);
    return DayPlan._(overdue, next, others);
  }
}
