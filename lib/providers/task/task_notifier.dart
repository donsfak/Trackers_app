import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/data/repositories/repository_exception.dart';
import 'package:trackers_app/providers/task/task_state.dart';
import 'package:trackers_app/utils/task_reminders.dart';

/// Owns the task list: every write goes to the repository, keeps the
/// reminders in step, then reloads the list.
class TaskNotifier extends Notifier<TaskState> {
  TaskRepository get _repository => ref.read(taskRepositoryProvider);
  TaskReminders get _reminders => ref.read(taskRemindersProvider);

  @override
  TaskState build() {
    // State cannot be written while build runs, so loading starts just after.
    Future.microtask(_init);
    return const TaskState.initial();
  }

  Future<void> _init() async {
    await getTasks();
    // A failed read must not wipe the reminders already scheduled.
    if (ref.mounted && state.error == null) {
      await _reminders.syncAll(state.tasks);
    }
  }

  /// Resolves to false when the task was not saved.
  Future<bool> createTask(Task task) => _run(
        'The task could not be created.',
        () async {
          final id = await _repository.createTask(task);
          await _reminders.sync(task.copyWith(id: id));
        },
      );

  Future<bool> updateTask(Task task) => updateTasks([task]);

  Future<bool> updateTasks(List<Task> tasks) => _run(
        'The task could not be updated.',
        () async {
          for (final task in tasks.map(_withCompletion).toList()) {
            await _repository.updateTask(task);
            await _reminders.sync(task);
          }
        },
      );

  Future<bool> deleteTask(Task task) => _run(
        'The task could not be deleted.',
        () async {
          await _repository.deleteTask(task);
          await _reminders.cancel(task.id!);
        },
      );

  Future<void> getTasks() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _reload();
  }

  /// Runs [write], then reloads the list. Resolves to whether [write] went
  /// through, even if reloading then failed: callers must not offer to save
  /// again what is already saved.
  ///
  /// Any failure ends up in [TaskState.error]: the repository's own message
  /// when it has one, [fallback] otherwise.
  Future<bool> _run(String fallback, Future<void> Function() write) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await write();
    } catch (e) {
      _fail(e, fallback);
      return false;
    }
    await _reload();
    return true;
  }

  Future<void> _reload() async {
    try {
      final tasks = await _repository.getAllTasks();
      state = state.copyWith(tasks: tasks, isLoading: false);
    } catch (e) {
      _fail(e, 'Your tasks could not be loaded.');
    }
  }

  void _fail(Object e, String fallback) {
    debugPrint('TaskNotifier: $e');
    state = state.copyWith(
      isLoading: false,
      error: e is RepositoryException ? e.message : fallback,
    );
  }

  /// Dates the completion when a task gets done, and clears it on reopening.
  Task _withCompletion(Task task) {
    if (!task.isCompleted) return task.withCompletedAt(null);
    final wasCompleted =
        state.tasks.any((t) => t.id == task.id && t.isCompleted);
    return wasCompleted ? task : task.withCompletedAt(clock.now());
  }
}
