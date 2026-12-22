// lib/providers/task/task_notifier.dart

// ignore_for_file: avoid_print

import 'package:clock/clock.dart';
import 'package:flutter/material.dart'; // Pour @immutable si TaskState ici
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/task/task_state.dart';
import 'package:trackers_app/utils/task_reminders.dart';
// Importer les exceptions spécifiques
import 'package:trackers_app/data/repositories/repository_exception.dart';

// final taskProvider = StateNotifierProvider<TaskNotifier, TaskState>((ref) { /* ... */ });

class TaskNotifier extends StateNotifier<TaskState> {
  final TaskRepository _repository;
  final TaskReminders _reminders;

  // Assurez-vous d'utiliser la version de TaskState avec isLoading et error
  TaskNotifier(this._repository, this._reminders)
      : super(const TaskState.initial()) {
    _init();
  }

  Future<void> _init() async {
    await getTasks();
    // Un échec de lecture ne doit pas effacer les rappels existants
    if (mounted && state.error == null) await _reminders.syncAll(state.tasks);
  }

  /// Resolves to false when the task was not saved.
  Future<bool> createTask(Task task) async {
    // Début action, indiquer chargement, effacer erreur précédente
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final id = await _repository.createTask(task);
      await _reminders.sync(task.copyWith(id: id));
      await getTasks(); // Recharge la liste (met à jour loading/success)
      return true;
    } on RepositoryException catch (e) {
      // Erreur spécifique du Repository attrapée
      debugPrint("TaskNotifier createTask Repo Error: $e");
      state = state.copyWith(
          isLoading: false,
          error:
              e.message); // Met à jour l'état avec le message d'erreur du Repo
      return false;
    } catch (e) {
      // Attraper toute autre erreur inattendue
      debugPrint("TaskNotifier createTask Unexpected Error: $e");
      state = state.copyWith(
          isLoading: false,
          error: "The task could not be created."); // Message générique
      return false;
    }
  }

  // Date la fin au moment où la tâche se termine, et l'efface si elle rouvre
  Task _withCompletion(Task task) {
    if (!task.isCompleted) return task.withCompletedAt(null);
    final wasCompleted =
        state.tasks.any((t) => t.id == task.id && t.isCompleted);
    return wasCompleted ? task : task.withCompletedAt(clock.now());
  }

  Future<void> updateTask(Task task) => updateTasks([task]);

  Future<void> updateTasks(List<Task> tasks) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      for (final task in tasks.map(_withCompletion).toList()) {
        await _repository.updateTask(task);
        await _reminders.sync(task);
      }
      await getTasks(); // Recharge
    } on RepositoryException catch (e) {
      debugPrint("TaskNotifier updateTask Repo Error: $e");
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      debugPrint("TaskNotifier updateTask Unexpected Error: $e");
      state = state.copyWith(
          isLoading: false, error: "The task could not be updated.");
    }
  }

  Future<void> deleteTask(Task task) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.deleteTask(task);
      await _reminders.cancel(task.id!);
      await getTasks(); // Recharge
    } on RepositoryException catch (e) {
      debugPrint("TaskNotifier deleteTask Repo Error: $e");
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      debugPrint("TaskNotifier deleteTask Unexpected Error: $e");
      state = state.copyWith(
          isLoading: false, error: "The task could not be deleted.");
    }
  }

  Future<void> getTasks() async {
    // Début chargement, efface erreur précédente
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final tasks = await _repository.getAllTasks();
      state = state.copyWith(tasks: tasks, isLoading: false); // Succès
      print('Tâches chargées: ${tasks.length}');
    } on RepositoryException catch (e) {
      debugPrint("TaskNotifier getTasks Repo Error: $e");
      state = state.copyWith(
          isLoading: false, error: e.message); // Erreur spécifique
    } catch (e) {
      debugPrint("TaskNotifier getTasks Unexpected Error: $e");
      state = state.copyWith(
          isLoading: false,
          error: "Your tasks could not be loaded."); // Erreur générique
    }
  }
}
