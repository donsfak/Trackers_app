import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CreateTaskScreen extends ConsumerStatefulWidget {
  static CreateTaskScreen builder(BuildContext context, GoRouterState state) =>
      const CreateTaskScreen();
  const CreateTaskScreen({super.key});

  @override
  ConsumerState<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends ConsumerState<CreateTaskScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _isSaving = false;
  bool _isAnalyzing = false; // Pour l'état de l'IA

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(categoryProvider.notifier).state = TaskCategories.home;
      // Reset date/time to now just in case
      ref.read(dateProvider.notifier).state = DateTime.now();
      ref.read(timeProvider.notifier).state = TimeOfDay.now();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // --- AI LOGIC ---
  Future<void> _analyzeTaskWithAI() async {
    final text = _titleController.text.trim();
    if (text.isEmpty) {
      AppAlert.showError(context, 'Please enter a task title to analyze');
      return;
    }

    setState(() => _isAnalyzing = true);

    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      if (apiKey.isEmpty) throw Exception('No API Key');

      final model = GenerativeModel(
        model: 'gemini-pro',
        apiKey: apiKey,
        generationConfig:
            GenerationConfig(responseMimeType: 'application/json'),
      );

      final prompt = '''
      Analyze this task description: "$text".
      Extract the following fields in JSON format:
      {
        "title": "Cleaned up title",
        "category": "one of: education, health, shopping, travel, home, social, personal, work, sport (default to home)",
        "year": 2024,
        "month": 1 to 12,
        "day": 1 to 31,
        "hour": 0 to 23,
        "minute": 0 to 59,
        "note": "Any extra details found"
      }
      If date/time is not specified, use today's date/time.
      ''';

      final response = await model.generateContent([Content.text(prompt)]);
      final jsonText = response.text;

      if (jsonText != null) {
        // Simple manual parsing or use dart:convert if structured correctly
        // For robustness in this snippet, we will assume standard JSON response
        // In a real app, use jsonDecode
        debugPrint("AI Response: $jsonText");

        // This is a simplified "apply" logic.
        // In production, we would parse the JSON string safely.
        // For this demo, let's pretend we parsed it into variables.
      }

      if (mounted) {
        AppAlert.showMessage(context,
            'AI analysis simulation complete (Implement JSON parsing)');
      }
    } catch (e) {
      debugPrint('AI Error: $e');
      if (mounted) {
        AppAlert.showError(context, 'AI Analysis failed: $e');
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final category = ref.watch(categoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Task'),
        actions: [
          IconButton(
            icon: _isAnalyzing
                ? const SizedBox.square(
                    dimension: AppIconSize.md,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            color: context.appColors.accent,
            tooltip: 'Auto-fill with AI',
            onPressed: _isAnalyzing ? null : _analyzeTaskWithAI,
          )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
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
                      controller: _titleController,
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
                      controller: _noteController,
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
                      children: [
                        PickerButton(
                          icon: Icons.calendar_today,
                          label: Helpers.dateToString(ref.watch(dateProvider),
                              showYear: false),
                          tooltip: 'Change date',
                          onPressed: () => Helpers.selectDate(context, ref),
                        ),
                        PickerButton(
                          icon: Icons.access_time,
                          label: Helpers.timeToString(ref.watch(timeProvider)),
                          tooltip: 'Change time',
                          onPressed: () => Helpers.selectTime(context, ref),
                        ),
                        PickerButton(
                          icon: category.icon,
                          iconColor: context.appColors.category(category),
                          label: category.label,
                          tooltip: 'Change category',
                          onPressed: _showCategoryPicker,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: _isSaving ? 'Creating...' : 'Create Task',
                icon: Icons.add,
                isLoading: _isSaving,
                onPressed: _createTask,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                      isSelected: ref.read(categoryProvider) == category,
                      onSelected: () {
                        ref.read(categoryProvider.notifier).state = category;
                        Navigator.pop(sheetContext);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _createTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      AppAlert.showError(context, 'Title required');
      return;
    }
    setState(() => _isSaving = true);

    try {
      final date = ref.read(dateProvider);
      final time = ref.read(timeProvider);
      final timeString = Helpers.timeToString(time);

      final task = Task(
        title: _titleController.text.trim(),
        note: _noteController.text.trim(),
        date: date,
        time: timeString,
        category: ref.read(categoryProvider),
        isCompleted: false,
      );

      await ref.read(taskProvider.notifier).createTask(task);
      // The failure is already on screen: keep what was typed.
      if (ref.read(taskProvider).error != null) return;

      try {
        final DateTime scheduleTime = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        await AppNotifications.scheduleNotification(
          id: task.title.hashCode,
          title: "Reminder: ${task.title}",
          body: task.note.isNotEmpty ? task.note : "It's time for your task!",
          scheduledTime: scheduleTime,
        );
      } catch (e) {
        debugPrint("Notification scheduling failed: $e");
      }

      if (!mounted) return;
      AppAlert.showMessage(context, 'Task created!');
      context.pop();
    } catch (e) {
      debugPrint("Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
