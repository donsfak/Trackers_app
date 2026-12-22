import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

class CreateTaskScreen extends ConsumerWidget {
  const CreateTaskScreen({super.key, this.date});

  /// The route's extra is the day to start from; today without one.
  static CreateTaskScreen builder(BuildContext context, GoRouterState state) =>
      CreateTaskScreen(date: state.extra as DateTime?);

  final DateTime? date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Task')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: TaskForm(
            initial: Task(
              title: '',
              note: '',
              time: '',
              date: DateUtils.dateOnly(date ?? DateTime.now()),
              category: TaskCategories.home,
              isCompleted: false,
            ),
            submitLabel: 'Create Task',
            submitIcon: Icons.add,
            onSubmit: (task) async {
              final saved =
                  await ref.read(taskProvider.notifier).createTask(task);
              // The failure is already on screen: keep what was typed.
              if (!context.mounted || !saved) return;
              // Saved, but the list may have failed to reload: Home says so.
              if (ref.read(taskProvider).error == null) {
                AppAlert.showMessage(context, 'Task created!');
              }
              context.pop();
            },
          ),
        ),
      ),
    );
  }
}
