import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(theme: lightMode, home: Scaffold(body: child)),
    );

void main() {
  final task = Task(
    id: 1,
    title: 'Review the budget',
    note: 'Q4',
    time: '9:00 AM',
    date: DateTime(2026),
    category: TaskCategories.work,
    isCompleted: false,
  );

  testWidgets('TaskCard separates opening from completing', (tester) async {
    final calls = <String>[];
    await pump(
      tester,
      TaskCard(
        task: task,
        onTap: () => calls.add('open'),
        onToggle: () => calls.add('toggle'),
      ),
    );
    await tester.tap(find.text('Review the budget'));
    await tester.tap(find.byTooltip('Mark as done'));
    expect(calls, ['open', 'toggle']);
    expect(find.bySemanticsLabel(RegExp('Work')), findsOneWidget);
  });

  testWidgets('TaskCard meets tap target and label guidelines', (tester) async {
    await pump(tester, TaskCard(task: task, onTap: () {}, onToggle: () {}));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('AppButton ignores taps while loading', (tester) async {
    var taps = 0;
    await pump(
      tester,
      AppButton(label: 'Save', isLoading: true, onPressed: () => taps++),
    );
    await tester.tap(find.text('Save'));
    expect(taps, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('confirmDelete is false when dismissed', (tester) async {
    bool? result;
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              result = await AppAlert.confirmDelete(context, 'Task'),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
