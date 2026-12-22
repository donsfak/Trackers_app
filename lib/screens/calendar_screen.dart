import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:trackers_app/config/routes/route_location.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/utils/task_actions.dart';
import 'package:trackers_app/widgets/widgets.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskProvider);
    final selectedDate = ref.watch(dateProvider);

    List<Task> getTasksForDay(DateTime day) =>
        taskState.tasks.where((task) => isSameDay(task.date, day)).toList();

    final dayTasks = getTasksForDay(selectedDate)..sort(Helpers.compareByTime);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.sm),
        TableCalendar<Task>(
          firstDay: Helpers.firstDate,
          lastDay: Helpers.lastDate,
          focusedDay: selectedDate,
          selectedDayPredicate: (day) => isSameDay(selectedDate, day),
          calendarFormat: _calendarFormat,
          eventLoader: getTasksForDay,
          startingDayOfWeek: StartingDayOfWeek.monday,
          daysOfWeekHeight:
              MediaQuery.textScalerOf(context).scale(AppSpacing.lg),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: _dayStyle(context.colorScheme.onSurfaceVariant),
            weekendStyle: _dayStyle(context.colorScheme.onSurfaceVariant),
          ),
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            // The dots sit under the day's circle, not over it.
            cellMargin: const EdgeInsets.all(AppSpacing.xs),
            markersAnchor: 0,
            markersMaxCount: 3,
            defaultTextStyle: _dayStyle(context.colorScheme.onSurface),
            weekendTextStyle: _dayStyle(context.colorScheme.onSurfaceVariant),
            todayTextStyle: _dayStyle(context.colorScheme.onSurface),
            selectedTextStyle: _dayStyle(context.colorScheme.onPrimary),
            selectedDecoration: BoxDecoration(
              color: context.colorScheme.primary,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              border: Border.all(color: context.appColors.accent),
              shape: BoxShape.circle,
            ),
            markerDecoration: BoxDecoration(
              color: context.appColors.accent,
              shape: BoxShape.circle,
            ),
          ),
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: context.textTheme.titleLarge!,
            leftChevronIcon: const Icon(Icons.chevron_left),
            rightChevronIcon: const Icon(Icons.chevron_right),
          ),
          onDaySelected: (selectedDay, focusedDay) {
            if (!isSameDay(selectedDate, selectedDay)) {
              ref.read(dateProvider.notifier).selectDay(selectedDay);
            }
          },
          onFormatChanged: (format) {
            if (_calendarFormat != format) {
              setState(() => _calendarFormat = format);
            }
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: SectionHeader(
            title: 'Tasks for ${Helpers.dateToString(selectedDate)}',
            count: dayTasks.length,
          ),
        ),
        Expanded(
          child: dayTasks.isEmpty
              ? const EmptyState(
                  icon: Icons.event_available,
                  message: 'No tasks for this day',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.fabClearance,
                  ),
                  itemCount: dayTasks.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final task = dayTasks[index];
                    return TaskCard(
                      task: task,
                      onTap: () =>
                          context.push(RouteLocation.modifyTask, extra: task),
                      onToggle: () => toggleTask(context, ref, task),
                    );
                  },
                ),
        ),
      ],
    );
  }

  TextStyle _dayStyle(Color color) =>
      context.textTheme.bodyMedium!.copyWith(color: color);
}
