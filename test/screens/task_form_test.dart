import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

void main() {
  final initial = Task(
    id: 7,
    title: 'Run',
    note: 'Easy',
    time: '14:30',
    date: DateTime(2026, 5, 10),
    category: TaskCategories.sport,
    isCompleted: true,
  );

  Future<List<Task>> pumpForm(WidgetTester tester, Task task) async {
    final submitted = <Task>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: lightMode,
        home: Scaffold(
          body: SingleChildScrollView(
            child: TaskForm(
              initial: task,
              submitLabel: 'Save',
              submitIcon: Icons.check,
              onSubmit: (task) async => submitted.add(task),
            ),
          ),
        ),
      ),
    );
    return submitted;
  }

  testWidgets('saving without a change keeps every field', (tester) async {
    final submitted = await pumpForm(tester, initial);
    await tester.tap(find.text('Save'));
    await tester.pump();
    final time = Helpers.stringToTimeOfDay(submitted.single.time);
    expect(time, const TimeOfDay(hour: 14, minute: 30));
    expect(submitted.single.copyWith(time: '14:30'), initial);
  });

  testWidgets('the time can be removed', (tester) async {
    final submitted = await pumpForm(tester, initial);
    expect(find.text('This time has passed: no reminder'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove time'));
    await tester.pump();
    expect(find.text('Add time'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(submitted.single.time, isEmpty);
  });

  testWidgets('the category is picked in the sheet', (tester) async {
    final submitted = await pumpForm(tester, initial);
    await tester.tap(find.text('Sport'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(submitted.single.category, TaskCategories.travel);
  });

  testWidgets('an empty title is refused', (tester) async {
    final submitted = await pumpForm(tester, initial.copyWith(title: ''));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(submitted, isEmpty);
    expect(find.text('Title required'), findsOneWidget);
  });
}
