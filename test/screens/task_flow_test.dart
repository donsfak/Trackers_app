import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/app/trackers_app.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/screens/focus_screen.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

import '../support/fake_task_repository.dart';

Task task(int id, String title, String time, {DateTime? date}) => Task(
      id: id,
      title: title,
      note: '',
      time: time,
      date: date ?? DateUtils.dateOnly(DateTime.now()),
      category: TaskCategories.work,
      isCompleted: false,
    );

Future<ProviderContainer> pumpApp(
  WidgetTester tester,
  FakeTaskRepository repository,
) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [taskRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const TrackersApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  final yesterday = DateUtils.addDaysToDate(DateTime.now(), -1);

  testWidgets('home lists the day in chronological order', (tester) async {
    // Without a time, so that none becomes the "next" task.
    await pumpApp(
      tester,
      FakeTaskRepository([
        task(1, 'Someday', ''),
        task(2, 'Late one', '10:00 AM', date: yesterday),
        task(3, 'Late too', '9:00 AM', date: yesterday),
      ]),
    );
    final cards = tester.widgetList<TaskCard>(
      find.byType(TaskCard, skipOffstage: false),
    );
    expect(cards.map((c) => c.task.title).take(3),
        ['Late too', 'Late one', 'Someday']);
  });

  testWidgets('completing a task can be undone', (tester) async {
    final repository = FakeTaskRepository([task(1, 'Run', '')]);
    await pumpApp(tester, repository);
    await tester.tap(find.byTooltip('Mark as done'));
    await tester.pumpAndSettle();
    expect(repository.tasks.single.isCompleted, isTrue);
    expect(repository.tasks.single.completedAt, isNotNull);
    expect(find.text('Run'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(repository.tasks.single.isCompleted, isFalse);
    expect(repository.tasks.single.completedAt, isNull);
    expect(find.text('Run'), findsOneWidget);
  });

  testWidgets('overdue tasks move together, and back', (tester) async {
    final repository = FakeTaskRepository([
      for (var i = 1; i <= 5; i++) task(i, 'Late $i', '', date: yesterday),
    ]);
    await pumpApp(tester, repository);
    expect(find.text('5 tasks'), findsOneWidget);
    expect(find.text('Late 4', skipOffstage: false), findsNothing);

    await tester.tap(find.text('Reschedule'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    final tomorrow = DateUtils.addDaysToDate(DateTime.now(), 1);
    expect(
      repository.tasks.every((t) => DateUtils.isSameDay(t.date, tomorrow)),
      isTrue,
    );
    expect(find.text('Overdue'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Overdue'), findsOneWidget);
  });

  testWidgets('a failed creation is reported and keeps the form',
      (tester) async {
    final repository = FakeTaskRepository()..failWrites = true;
    await pumpApp(tester, repository);
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Buy rice');
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();

    expect(find.text('Write failed.'), findsOneWidget);
    expect(find.text('Task created!'), findsNothing);
    expect(find.text('Buy rice'), findsOneWidget);
  });

  testWidgets('a task saved but not reloaded cannot be created twice',
      (tester) async {
    final repository = FakeTaskRepository();
    await pumpApp(tester, repository);
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    repository.failReads = true;
    await tester.enterText(find.byType(TextField).first, 'Buy rice');
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();

    expect(repository.tasks, hasLength(1));
    expect(find.text('Read failed.'), findsOneWidget);
    expect(find.text('Create Task'), findsNothing);
  });

  testWidgets('deleting asks first', (tester) async {
    final repository = FakeTaskRepository([task(1, 'Run', '')]);
    await pumpApp(tester, repository);
    await tester.tap(find.byType(TaskCard).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.tasks, hasLength(1));

    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(repository.tasks, isEmpty);
    expect(find.text('Task deleted!'), findsOneWidget);
  });

  testWidgets('a task started from the calendar takes the chosen day',
      (tester) async {
    final repository = FakeTaskRepository();
    final container = await pumpApp(tester, repository);
    final day = DateTime(2030, 6, 15);
    container.read(dateProvider.notifier).selectDay(day);
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Buy rice');
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();
    expect(repository.tasks.single.date, day);
    expect(repository.tasks.single.time, isEmpty);
  });

  testWidgets('a date far from today does not break the calendar',
      (tester) async {
    final container = await pumpApp(tester, FakeTaskRepository());
    container.read(dateProvider.notifier).selectDay(DateTime(2030, 6, 15));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Tasks for 15 Jun 2030', skipOffstage: false),
        findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('home shows a running focus session and leads back to it',
      (tester) async {
    final container = await pumpApp(tester, FakeTaskRepository());
    expect(find.text('Focus in progress'), findsNothing);

    container.read(focusTimerProvider.notifier).start();
    await tester.pump();
    expect(find.text('Focus in progress'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);

    await tester.tap(find.text('Focus in progress'));
    await tester.pumpAndSettle();
    expect(find.byType(FocusScreen), findsOneWidget);
    container.read(focusTimerProvider.notifier).reset();
  });
}
