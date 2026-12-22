import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/data/repositories/repository_exception.dart';

/// Keeps tasks in memory. Every write fails while [failWrites] is true.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository([List<Task> tasks = const []]) : tasks = [...tasks];

  final List<Task> tasks;
  bool failWrites = false;

  void _guard() {
    if (failWrites) throw RepositoryException('Write failed.');
  }

  @override
  Future<List<Task>> getAllTasks() async => [...tasks];

  @override
  Future<int> createTask(Task task) async {
    _guard();
    final id = tasks.length + 1;
    tasks.add(task.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateTask(Task task) async {
    _guard();
    tasks[tasks.indexWhere((t) => t.id == task.id)] = task;
  }

  @override
  Future<void> deleteTask(Task task) async {
    _guard();
    tasks.removeWhere((t) => t.id == task.id);
  }

  @override
  Future<Map<DateTime, int>> getTasksCountByDate() async => {};
}
