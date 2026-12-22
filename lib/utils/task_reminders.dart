import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/utils/app_notifications.dart';
import 'package:trackers_app/utils/helpers.dart';

final taskRemindersProvider = Provider((ref) => const TaskReminders());

/// Keeps one scheduled notification per task, identified by the task's id.
///
/// A reminder that cannot be scheduled never makes saving a task fail.
class TaskReminders {
  const TaskReminders();

  /// When [task] should ring, or null if it should not.
  static DateTime? reminderTime(Task task, {DateTime? now}) {
    final time = Helpers.stringToTimeOfDay(task.time);
    if (task.isCompleted || time == null) return null;
    final at = DateTime(
      task.date.year,
      task.date.month,
      task.date.day,
      time.hour,
      time.minute,
    );
    return at.isAfter(now ?? DateTime.now()) ? at : null;
  }

  /// Schedules, moves or removes the reminder to match [task].
  Future<void> sync(Task task) => _guard(() async {
        await AppNotifications.cancel(task.id!);
        await _schedule(task);
      });

  Future<void> cancel(int taskId) =>
      _guard(() => AppNotifications.cancel(taskId));

  /// Rebuilds every reminder. Also drops those that older versions of the app
  /// identified by the task's title.
  Future<void> syncAll(List<Task> tasks) => _guard(() async {
        await AppNotifications.cancelPending();
        for (final task in tasks) {
          await _schedule(task);
        }
      });

  Future<void> _schedule(Task task) async {
    final at = reminderTime(task);
    if (at == null) return;
    await AppNotifications.scheduleNotification(
      id: task.id!,
      title: 'Reminder: ${task.title}',
      body: task.note.isNotEmpty ? task.note : "It's time for your task!",
      scheduledTime: at,
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Reminder error: $e');
    }
  }
}
