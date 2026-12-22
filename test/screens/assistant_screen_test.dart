import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/screens/ai_chat_screen.dart';

import '../support/fake_language_model.dart';
import '../support/fake_task_repository.dart';

void main() {
  Future<FakeTaskRepository> pump(
    WidgetTester tester,
    FakeLanguageModel model,
  ) async {
    final repository = FakeTaskRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(repository),
          languageModelProvider.overrideWithValue(model),
        ],
        child: MaterialApp(theme: lightMode, home: const AiChatScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
  }

  testWidgets('the model is downloaded only when the user asks',
      (tester) async {
    final model = FakeLanguageModel(installed: false);
    await pump(tester, model);
    expect(find.textContaining('590 MB'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Download model'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a failed download can be tried again', (tester) async {
    final model = FakeLanguageModel(installed: false)
      ..installError = Exception('offline');
    await pump(tester, model);
    await tester.tap(find.text('Download model'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);

    model.installError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Download model'), findsOneWidget);
  });

  testWidgets('a draft is saved only once the user confirms it',
      (tester) async {
    final model = FakeLanguageModel(
      reply: '{"title": "Buy rice", "date": "2099-01-02", "time": "9:00", '
          '"category": "shopping"}',
    );
    final repository = await pump(tester, model);
    await ask(tester, 'acheter du riz le 2 janvier à 9h');

    expect(model.prompts, ['acheter du riz le 2 janvier à 9h']);
    expect(find.text('Buy rice'), findsOneWidget);
    expect(await repository.getAllTasks(), isEmpty);

    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    final tasks = await repository.getAllTasks();
    expect(tasks.single.title, 'Buy rice');
    expect(tasks.single.date, DateTime(2099, 1, 2));
    expect(find.text('Create task'), findsNothing);
    expect(find.text('Created "Buy rice".'), findsOneWidget);
  });

  testWidgets('a discarded draft saves nothing', (tester) async {
    final model = FakeLanguageModel(reply: '{"title": "Run"}');
    final repository = await pump(tester, model);
    await ask(tester, 'run');
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Create task'), findsNothing);
    expect(await repository.getAllTasks(), isEmpty);
  });

  testWidgets('an answer that is not a task is shown as is', (tester) async {
    final model = FakeLanguageModel(reply: '{"error": "Only tasks, sorry."}');
    await pump(tester, model);
    await ask(tester, 'what is the weather?');
    expect(find.text('Only tasks, sorry.'), findsOneWidget);
    expect(find.text('Create task'), findsNothing);
  });

  testWidgets('a failed save keeps the draft', (tester) async {
    final model = FakeLanguageModel(reply: '{"title": "Run"}');
    final repository = await pump(tester, model);
    repository.failWrites = true;
    await ask(tester, 'run');
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(find.text('Create task'), findsOneWidget);
  });

  testWidgets('tapping Create task twice saves the task once', (tester) async {
    final model = FakeLanguageModel(reply: '{"title": "Run"}');
    final repository = await pump(tester, model);
    await ask(tester, 'run');
    await tester.tap(find.text('Create task'));
    await tester.tap(find.text('Create task'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(await repository.getAllTasks(), hasLength(1));
  });

  testWidgets('a draft saved but not reloaded is not offered again',
      (tester) async {
    final model = FakeLanguageModel(reply: '{"title": "Run"}');
    final repository = await pump(tester, model);
    await ask(tester, 'run');
    repository.failReads = true;
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();
    expect(repository.tasks, hasLength(1));
    expect(find.text('Create task'), findsNothing);
  });
}
