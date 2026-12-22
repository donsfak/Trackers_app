import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/providers/task/task_provider.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/section_header.dart';

/// Completes or reopens [task]. Completing can be undone, since the task may
/// leave the list it was in.
Future<void> toggleTask(BuildContext context, WidgetRef ref, Task task) async {
  final completes = !task.isCompleted;
  final notifier = ref.read(taskProvider.notifier);
  await notifier.updateTask(task.copyWith(isCompleted: completes));
  if (!context.mounted || !completes) return;
  if (ref.read(taskProvider).error != null) return;
  AppAlert.showUndo(
    context,
    'Task completed',
    onUndo: () => notifier.updateTask(task),
  );
}

/// Asks for a day, then moves [tasks] to it.
Future<void> rescheduleTasks(
  BuildContext context,
  WidgetRef ref,
  List<Task> tasks,
) async {
  final date = await showModalBottomSheet<DateTime>(
    context: context,
    builder: (_) => const _RescheduleSheet(),
  );
  if (date == null || !context.mounted) return;

  final notifier = ref.read(taskProvider.notifier);
  await notifier
      .updateTasks([for (final task in tasks) task.copyWith(date: date)]);
  if (!context.mounted || ref.read(taskProvider).error != null) return;
  AppAlert.showUndo(
    context,
    '${tasks.length == 1 ? '1 task' : '${tasks.length} tasks'} moved to '
    '${Helpers.dateToString(date, showYear: false)}',
    onUndo: () => notifier.updateTasks(tasks),
  );
}

class _RescheduleSheet extends StatelessWidget {
  const _RescheduleSheet();

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SectionHeader(title: 'Move overdue tasks to'),
          ),
          const SizedBox(height: AppSpacing.xs),
          ListTile(
            leading: const Icon(Icons.today),
            title: const Text('Today'),
            onTap: () => Navigator.pop(context, today),
          ),
          ListTile(
            leading: const Icon(Icons.event),
            title: const Text('Tomorrow'),
            onTap: () =>
                Navigator.pop(context, DateUtils.addDaysToDate(today, 1)),
          ),
          ListTile(
            leading: const Icon(Icons.edit_calendar),
            title: const Text('Pick a date'),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: today,
                firstDate: today,
                lastDate: Helpers.lastDate,
              );
              if (picked != null && context.mounted) {
                Navigator.pop(context, picked);
              }
            },
          ),
        ],
      ),
    );
  }
}
