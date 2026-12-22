import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/app/trackers_app.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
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
  testWidgets('home lists the day in chronological order', (tester) async {
    await pumpApp(
      tester,
      FakeTaskRepository([
        task(1, 'Dinner', '7:30 PM'),
        task(2, 'Meeting', '10:00 AM'),
        task(3, 'Run', '9:00 AM'),
      ]),
    );
    final cards = tester.widgetList<TaskCard>(
      find.byType(TaskCard, skipOffstage: false),
    );
    expect(
        cards.take(3).map((c) => c.task.title), ['Run', 'Meeting', 'Dinner']);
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

  testWidgets('deleting asks first', (tester) async {
    final repository = FakeTaskRepository([task(1, 'Run', '9:00 AM')]);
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

  testWidgets('a date far from today does not break the calendar',
      (tester) async {
    final container = await pumpApp(tester, FakeTaskRepository());
    container.read(dateProvider.notifier).state = DateTime(2030, 6, 15);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('15 Jun 2030'), findsOneWidget);
  });
}
