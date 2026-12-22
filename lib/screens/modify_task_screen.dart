import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackers_app/config/routes/route_location.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

class ModifyTaskScreen extends ConsumerWidget {
  const ModifyTaskScreen({super.key, required this.task});

  static ModifyTaskScreen builder(BuildContext context, GoRouterState state) {
    final task = state.extra as Task?;
    if (task == null) {
      throw Exception('No task provided to ModifyTaskScreen');
    }
    return ModifyTaskScreen(task: task);
  }

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Task'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: context.colorScheme.error,
            tooltip: 'Delete task',
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TaskForm(
                initial: task,
                submitLabel: 'Update Task',
                submitIcon: Icons.check,
                onSubmit: (task) async {
                  final saved =
                      await ref.read(taskProvider.notifier).updateTask(task);
                  if (!context.mounted || !saved) return;
                  // Saved, but the list may have failed to reload: Home says so.
                  if (ref.read(taskProvider).error == null) {
                    AppAlert.showMessage(context, 'Task updated!');
                  }
                  context.pop();
                },
              ),
              if (!task.isCompleted) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Start Focus Session',
                  icon: Icons.timer_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () =>
                      context.push(RouteLocation.focus, extra: task),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (!await AppAlert.confirmDelete(context, task.title)) return;
    final deleted = await ref.read(taskProvider.notifier).deleteTask(task);
    if (!context.mounted || !deleted) return;
    if (ref.read(taskProvider).error == null) {
      AppAlert.showMessage(context, 'Task deleted!');
    }
    context.pop();
  }
}
