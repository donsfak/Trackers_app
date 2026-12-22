import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/utils/task_reminders.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/app_button.dart';
import 'package:trackers_app/widgets/category_chip.dart';
import 'package:trackers_app/widgets/picker_button.dart';
import 'package:trackers_app/widgets/section_header.dart';

/// Edits a task's fields. Creating and editing share it.
///
/// It keeps its own state: nothing outside changes until [onSubmit].
class TaskForm extends StatefulWidget {
  const TaskForm({
    super.key,
    required this.initial,
    required this.submitLabel,
    required this.submitIcon,
    required this.onSubmit,
  });

  final Task initial;
  final String submitLabel;
  final IconData submitIcon;

  /// Saves the task. The button shows its progress until it completes.
  final Future<void> Function(Task task) onSubmit;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  late final _title = TextEditingController(text: widget.initial.title);
  late final _note = TextEditingController(text: widget.initial.note);
  late DateTime _date = widget.initial.date;
  late TimeOfDay? _time = Helpers.stringToTimeOfDay(widget.initial.time);
  late TaskCategories _category = widget.initial.category;
  bool _isSaving = false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Task get _task => widget.initial.copyWith(
        title: _title.text.trim(),
        note: _note.text.trim(),
        date: _date,
        time: _time == null ? '' : Helpers.timeToString(_time!),
        category: _category,
      );

  /// What will happen at the chosen time, so that no reminder is a surprise.
  String get _reminderHint {
    if (_time == null) return 'Add a time to get a reminder';
    return TaskReminders.reminderTime(_task.copyWith(isCompleted: false)) ==
            null
        ? 'This time has passed: no reminder'
        : "You'll get a reminder at this time";
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _title,
                style: context.textTheme.headlineSmall,
                decoration: const InputDecoration(
                  hintText: 'What needs to be done?',
                  border: InputBorder.none,
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
              const Divider(),
              TextField(
                controller: _note,
                decoration: const InputDecoration(
                  hintText: 'Add a note...',
                  icon: Icon(Icons.notes),
                  border: InputBorder.none,
                ),
                maxLines: null,
                minLines: 2,
              ),
              const Divider(),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PickerButton(
                    icon: Icons.calendar_today,
                    label: Helpers.dateToString(
                      _date,
                      showYear: _date.year != DateTime.now().year,
                    ),
                    tooltip: 'Change date',
                    onPressed: _pickDate,
                  ),
                  PickerButton(
                    icon: Icons.access_time,
                    label: _time == null
                        ? 'Add time'
                        : Helpers.timeToString(_time!),
                    tooltip: _time == null ? 'Add time' : 'Change time',
                    onPressed: _pickTime,
                    onCleared: _time == null
                        ? null
                        : () => setState(() => _time = null),
                    clearTooltip: 'Remove time',
                  ),
                  PickerButton(
                    icon: _category.icon,
                    iconColor: context.appColors.category(_category),
                    label: _category.label,
                    tooltip: 'Change category',
                    onPressed: _pickCategory,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _reminderHint,
                style: context.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: widget.submitLabel,
          icon: widget.submitIcon,
          isLoading: _isSaving,
          onPressed: _submit,
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: Helpers.firstDate,
      lastDate: Helpers.lastDate,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<TaskCategories>(
      context: context,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Select Category'),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (final category in TaskCategories.values)
                    CategoryChip(
                      category: category,
                      isSelected: _category == category,
                      onSelected: () => Navigator.pop(context, category),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _category = picked);
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) {
      AppAlert.showError(context, 'Title required');
      return;
    }
    setState(() => _isSaving = true);
    await widget.onSubmit(_task);
    if (mounted) setState(() => _isSaving = false);
  }
}
