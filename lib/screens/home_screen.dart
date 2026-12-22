import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trackers_app/config/routes/route_location.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/screens/calendar_screen.dart';
import 'package:trackers_app/screens/search_screen.dart';
import 'package:trackers_app/utils/day_plan.dart';
import 'package:trackers_app/utils/task_actions.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  static HomeScreen builder(BuildContext context, GoRouterState state) =>
      const HomeScreen();
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _calendarIndex = 1;

  int _selectedIndex = 0; // 0: Home, 1: Calendar, 2: Activity

  @override
  Widget build(BuildContext context) {
    // Home stays mounted under every other route, so a failed action is
    // reported from here whichever screen started it.
    ref.listen<String?>(taskProvider.select((state) => state.error),
        (_, error) {
      if (error != null) AppAlert.showError(context, error);
    });

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: const [_Dashboard(), CalendarScreen(), ActivityView()],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        // From the calendar, the new task starts on the chosen day.
        onPressed: () => context.push(
          RouteLocation.createTask,
          extra:
              _selectedIndex == _calendarIndex ? ref.read(dateProvider) : null,
        ),
        tooltip: 'New task',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.calendar_today),
            label: 'Calendar',
          ),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Activity'),
        ],
      ),
    );
  }
}

/// Today: what is late, what comes next, then the rest of the day.
class _Dashboard extends ConsumerStatefulWidget {
  const _Dashboard();

  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  static const _collapsedOverdueCount = 3;

  TaskCategories? _categoryFilter; // Null = All
  bool _showAllOverdue = false;
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    // Keeps "next" and "today" true while the app stays open.
    _clock = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskProvider);
    final day = DayPlan.of(taskState.tasks, now: DateTime.now());
    final next = day.next;
    final overdue = _showAllOverdue
        ? day.overdue
        : day.overdue.take(_collapsedOverdueCount).toList();
    final tasks = day.others
        .where((task) =>
            _categoryFilter == null || task.category == _categoryFilter)
        .toList();

    return Column(
      children: [
        const _Header(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              const SizedBox(height: AppSpacing.lg),
              Text('Today', style: context.textTheme.displaySmall),
              Text(
                DateFormat('EEEE, MMM d').format(DateTime.now()),
                style: context.textTheme.bodyLarge
                    ?.copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              if (ref.watch(focusTimerProvider.select((s) => s.isRunning))) ...[
                const SizedBox(height: AppSpacing.xl),
                const _FocusBanner(),
              ],
              if (next != null) ...[
                const SizedBox(height: AppSpacing.xl),
                _NextCard(task: next),
              ],
              if (overdue.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                SectionHeader(
                  title: 'Overdue',
                  count: day.overdue.length,
                  action: TextButton(
                    onPressed: () => rescheduleTasks(context, ref, day.overdue),
                    child: const Text('Reschedule'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final task in overdue) _buildCard(task, isOverdue: true),
                if (day.overdue.length > _collapsedOverdueCount)
                  TextButton(
                    onPressed: () =>
                        setState(() => _showAllOverdue = !_showAllOverdue),
                    child: Text(_showAllOverdue ? 'Show less' : 'Show all'),
                  ),
              ],
              const SizedBox(height: AppSpacing.xl),
              SectionHeader(title: 'To-dos', count: tasks.length),
              const SizedBox(height: AppSpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final category in [null, ...TaskCategories.values])
                      CategoryChip(
                        category: category,
                        isSelected: _categoryFilter == category,
                        onSelected: () =>
                            setState(() => _categoryFilter = category),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (tasks.isEmpty)
                taskState.isLoading && taskState.tasks.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : EmptyState(
                        icon: Icons.task_alt,
                        message: _categoryFilter != null
                            ? 'No tasks in this category'
                            : next != null
                                ? 'Nothing else planned today'
                                : 'Nothing left to do today',
                      )
              else
                for (final task in tasks) _buildCard(task),
              const SizedBox(height: AppSpacing.fabClearance),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCard(Task task, {bool isOverdue = false}) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: TaskCard(
          task: task,
          isOverdue: isOverdue,
          onTap: () => context.push(RouteLocation.modifyTask, extra: task),
          onToggle: () => toggleTask(context, ref, task),
        ),
      );
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          IconButton.filledTonal(
            icon: const Icon(Icons.auto_fix_high),
            tooltip: 'AI Assistant',
            onPressed: () => context.push(RouteLocation.aiChat),
          ),
          Expanded(
            child: SearchBar(
              hintText: 'Search...',
              leading: const Icon(Icons.search),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
              backgroundColor: WidgetStatePropertyAll(
                context.colorScheme.surfaceContainer,
              ),
              elevation: const WidgetStatePropertyAll(0),
              hintStyle: WidgetStatePropertyAll(
                context.textTheme.bodyLarge
                    ?.copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              ),
            ),
          ),
          IconButton.filledTonal(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: () => ref
                .read(themeNotifierProvider.notifier)
                .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
          ),
        ],
      ),
    );
  }
}

/// The focus session running in the background; tapping it goes back to it.
class _FocusBanner extends ConsumerWidget {
  const _FocusBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(focusTimerProvider);
    final colors = context.colorScheme;
    final task = session.task;
    final time =
        AppBadge(label: session.remainingLabel, icon: Icons.access_time);
    // With large text, the time goes under the title, as on TaskCard.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.2;

    return Material(
      color: colors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(RouteLocation.focus, extra: task),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  color: session.mode == FocusMode.focus
                      ? context.appColors.accent
                      : context.appColors.success,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${session.mode.label} in progress',
                        style: context.textTheme.titleMedium,
                      ),
                      if (task != null)
                        Text(
                          task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      if (stacked) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        time,
                      ],
                    ],
                  ),
                ),
                if (!stacked) ...[
                  const SizedBox(width: AppSpacing.xs),
                  time,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The next task of the day, with what to do about it.
class _NextCard extends ConsumerWidget {
  const _NextCard({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final text = context.textTheme;

    return Material(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.heroStart, colors.heroEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: InkWell(
          onTap: () => context.push(RouteLocation.modifyTask, extra: task),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next at ${task.time}',
                  style: text.labelLarge?.copyWith(color: colors.onHeroMuted),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineSmall?.copyWith(color: colors.onHero),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.onHero,
                        foregroundColor: colors.heroStart,
                      ),
                      onPressed: () =>
                          context.push(RouteLocation.focus, extra: task),
                      icon: const Icon(Icons.timer_outlined),
                      label: const Text('Start focus'),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: colors.onHero,
                        minimumSize: const Size(64, 52),
                      ),
                      onPressed: () => toggleTask(context, ref, task),
                      icon: const Icon(Icons.check),
                      label: const Text('Done'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
