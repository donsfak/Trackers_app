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
  int _selectedIndex = 0; // 0: Home, 1: Calendar, 2: Activity

  @override
  Widget build(BuildContext context) {
    // Home stays mounted under every other route, so a failed action is
    // reported from here whichever screen started it.
    ref.listen(taskProvider.select((state) => state.error), (_, error) {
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
        onPressed: () => context.push(RouteLocation.createTask),
        tooltip: 'New task',
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: AppSpacing.xs,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(Icons.home, 'Home', 0),
            _buildNavItem(Icons.calendar_today, 'Calendar', 1),
            const SizedBox(width: 56), // Gap for FAB
            _buildNavItem(Icons.bar_chart, 'Activity', 2),
            const SizedBox(width: 48), // Balance right side
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;
    return Semantics(
      selected: isSelected,
      child: IconButton(
        tooltip: label,
        color: isSelected
            ? context.appColors.accent
            : context.colorScheme.onSurfaceVariant,
        icon: Icon(icon),
        onPressed: () => setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _Dashboard extends ConsumerStatefulWidget {
  const _Dashboard();

  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  TaskCategories? _categoryFilter; // Null = All

  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskProvider);
    final selectedDate = ref.watch(dateProvider);

    final tasks = taskState.tasks
        .where((task) =>
            !task.isCompleted &&
            Helpers.isTaskFromSelectedDate(task, selectedDate) &&
            (_categoryFilter == null || task.category == _categoryFilter))
        .toList()
      ..sort(Helpers.compareByTime);
    final upcomingTasks = tasks.take(3).toList();

    return Column(
      children: [
        const _Header(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              const SizedBox(height: AppSpacing.lg),
              Text(
                DateUtils.isSameDay(selectedDate, DateTime.now())
                    ? 'Today'
                    : Helpers.dateToString(selectedDate),
                style: context.textTheme.displaySmall,
              ),
              Text(
                DateFormat('EEEE, MMM d').format(selectedDate),
                style: context.textTheme.bodyLarge
                    ?.copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              if (upcomingTasks.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxl),
                SectionHeader(
                  title: 'Upcoming focus',
                  count: upcomingTasks.length,
                ),
                const SizedBox(height: AppSpacing.md),
                _UpcomingCard(tasks: upcomingTasks),
              ],
              const SizedBox(height: AppSpacing.xxl),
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
                    : const EmptyState(
                        icon: Icons.task_alt,
                        message: 'No tasks for this selection',
                      )
              else
                for (final task in tasks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: TaskCard(
                      task: task,
                      onTap: () =>
                          context.push(RouteLocation.modifyTask, extra: task),
                      onToggle: () => ref
                          .read(taskProvider.notifier)
                          .updateTask(task.copyWith(isCompleted: true)),
                    ),
                  ),
              const SizedBox(height: AppSpacing.fabClearance),
            ],
          ),
        ),
      ],
    );
  }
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

/// The next task of the day, then the times of the ones that follow.
class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.tasks});

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = context.textTheme;
    final next = tasks.first;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          colors: [colors.heroStart, colors.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  next.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(color: colors.onHero),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppBadge(
                label: 'NEXT',
                backgroundColor: colors.onHero,
                foregroundColor: colors.heroStart,
              ),
            ],
          ),
          Text(
            next.time.isNotEmpty ? next.time : 'No time set',
            style: text.bodyMedium?.copyWith(color: colors.onHeroMuted),
          ),
          for (final task in tasks.skip(1)) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: colors.onHeroMuted),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  task.time.isNotEmpty ? task.time : '--:--',
                  style: text.bodySmall?.copyWith(color: colors.onHeroMuted),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
