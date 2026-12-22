import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/screens/focus_screen.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

import '../support/fake_task_repository.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child,
          [List<Task> tasks = const []]) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(FakeTaskRepository(tasks)),
          ],
          child: MaterialApp(theme: lightMode, home: Scaffold(body: child)),
        ),
      );

  testWidgets('the timer catches up after the app was suspended',
      (tester) async {
    var now = DateTime(2026, 5, 10, 9);
    await withClock(Clock(() => now), () async {
      await pump(tester, const FocusScreen());
      await tester.tap(find.byTooltip('Start'));
      now = now.add(const Duration(minutes: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('15:00'), findsOneWidget);

      await tester.tap(find.byTooltip('Pause'));
      now = now.add(const Duration(hours: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('15:00'), findsOneWidget);

      await tester.tap(find.byTooltip('Start'));
      now = now.add(const Duration(hours: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Focus session finished!'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('the timer keeps running after leaving the screen',
      (tester) async {
    var now = DateTime(2026, 5, 10, 9);
    await withClock(Clock(() => now), () async {
      await pump(tester, const FocusScreen());
      await tester.tap(find.byTooltip('Start'));
      await pump(tester, const SizedBox());
      expect(find.byType(FocusScreen), findsNothing);

      now = now.add(const Duration(minutes: 10));
      await tester.pump(const Duration(seconds: 1));
      await pump(tester, const FocusScreen());
      expect(find.text('15:00'), findsOneWidget);
      expect(find.text('Running'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause'));
    });
  });

  testWidgets('a day of the heatmap tells its count', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    await pump(tester, const ActivityView(), [
      for (var i = 1; i <= 2; i++)
        Task(
          id: i,
          title: '$i',
          note: '',
          time: '',
          date: today,
          category: TaskCategories.work,
          isCompleted: true,
        ),
    ]);
    await tester.pump();
    expect(find.text('2 tasks done this week'), findsOneWidget);
    expect(find.text('Active 1 of the last 7 days'), findsOneWidget);

    final label = '${Helpers.dateToString(today)}: 2 tasks done';
    final day = find.bySemanticsLabel(label);
    await tester.ensureVisible(day);
    await tester.pumpAndSettle();
    await tester.tap(day);
    await tester.pump();
    expect(find.text(label), findsOneWidget);
  });
}
