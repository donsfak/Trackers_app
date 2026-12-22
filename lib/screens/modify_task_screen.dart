import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackers_app/config/routes/route_location.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/providers/category_provider.dart';
import 'package:trackers_app/providers/date_provider.dart';
import 'package:trackers_app/providers/task/task_provider.dart';
import 'package:trackers_app/providers/time_provider.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

class ModifyTaskScreen extends ConsumerStatefulWidget {
  final Task task;

  const ModifyTaskScreen({super.key, required this.task});

  static ModifyTaskScreen builder(BuildContext context, GoRouterState state) {
    final task = state.extra as Task?;
    if (task == null) {
      throw Exception('No task provided to ModifyTaskScreen');
    }
    return ModifyTaskScreen(task: task);
  }

  @override
  ConsumerState<ModifyTaskScreen> createState() => _ModifyTaskScreenState();
}

class _ModifyTaskScreenState extends ConsumerState<ModifyTaskScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.task.title;
    _noteController.text = widget.task.note;
    Future.microtask(() {
      ref.read(dateProvider.notifier).state = widget.task.date;
      ref.read(timeProvider.notifier).state =
          Helpers.stringToTimeOfDay(widget.task.time) ?? TimeOfDay.now();
      ref.read(categoryProvider.notifier).state = widget.task.category;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final selectedCategory = ref.watch(categoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Task'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: colors.error,
            tooltip: 'Delete task',
            onPressed: _isSaving ? null : _deleteTask,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _titleController,
                style: context.textTheme.headlineSmall,
                decoration: const InputDecoration(
                  hintText: 'What needs to be done?',
                  border: InputBorder.none,
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionHeader(title: 'Category'),
              const SizedBox(height: AppSpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final category in TaskCategories.values)
                      CategoryChip(
                        category: category,
                        isSelected: selectedCategory == category,
                        onSelected: () => ref
                            .read(categoryProvider.notifier)
                            .state = category,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionHeader(title: 'Details'),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  PickerButton(
                    icon: Icons.calendar_today,
                    label: Helpers.dateToString(ref.watch(dateProvider)),
                    tooltip: 'Change date',
                    onPressed: () => Helpers.selectDate(context, ref),
                  ),
                  PickerButton(
                    icon: Icons.access_time,
                    label: Helpers.timeToString(ref.watch(timeProvider)),
                    tooltip: 'Change time',
                    onPressed: () => Helpers.selectTime(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    hintText: 'Add a note...',
                    icon: Icon(Icons.notes),
                    border: InputBorder.none,
                  ),
                  maxLines: 4,
                  minLines: 1,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: 'Start Focus Session',
                icon: Icons.timer_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () =>
                    context.push(RouteLocation.focus, extra: widget.task),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: _isSaving ? 'Updating...' : 'Update Task',
                icon: Icons.check,
                isLoading: _isSaving,
                onPressed: _updateTask,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _updateTask() async {
    if (_titleController.text.trim().isEmpty) {
      AppAlert.showError(context, 'Title required');
      return;
    }
    setState(() => _isSaving = true);
    try {
      final updatedTask = widget.task.copyWith(
        title: _titleController.text.trim(),
        note: _noteController.text.trim(),
        date: ref.read(dateProvider),
        time: Helpers.timeToString(ref.read(timeProvider)),
        category: ref.read(categoryProvider),
      );
      await ref.read(taskProvider.notifier).updateTask(updatedTask);
      if (!mounted || ref.read(taskProvider).error != null) return;
      AppAlert.showMessage(context, 'Task updated!');
      context.pop();
    } catch (e) {
      debugPrint("Error updating: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _deleteTask() async {
    if (!await AppAlert.confirmDelete(context, widget.task.title)) return;
    await ref.read(taskProvider.notifier).deleteTask(widget.task);
    if (!mounted || ref.read(taskProvider).error != null) return;
    AppAlert.showMessage(context, 'Task deleted!');
    context.pop();
  }
}
