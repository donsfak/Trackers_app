import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/data/assistant/gemini_client.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/assistant/task_assistant_provider.dart';
import 'package:trackers_app/screens/ai_chat_screen.dart';

import '../support/fake_task_repository.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    FakeTaskRepository repository, [
    MockClientHandler? handler,
  ]) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(repository),
            geminiClientProvider.overrideWithValue(handler == null
                ? null
                : GeminiClient(
                    apiKey: 'key',
                    model: 'm',
                    client: MockClient(handler),
                  )),
          ],
          child: MaterialApp(
            theme: lightMode,
            home: const SizedBox(),
            routes: {'/chat': (_) => const AiChatScreen()},
            initialRoute: '/chat',
          ),
        ),
      );

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
  }

  http.Response turn(Map<String, dynamic> part) => http.Response(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [part],
            },
          },
        ],
      }),
      200);

  Future<http.Response> gym(http.Request request) async =>
      request.body.contains('functionResponse')
          ? turn({'text': 'Answer'})
          : turn({
              'functionCall': {
                'name': 'createTask',
                'args': {
                  'title': 'Gym',
                  'date': '2026-05-11',
                  'category': 'sport',
                },
              },
            });

  testWidgets('without a key, says what is missing', (tester) async {
    await pump(tester, FakeTaskRepository());
    expect(find.textContaining('GEMINI_API_KEY'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('saves the task and confirms it', (tester) async {
    final repository = FakeTaskRepository();
    await pump(tester, repository, gym);
    await send(tester, 'Gym on May 11');
    expect(repository.tasks.single.title, 'Gym');
    expect(find.text('Task created!'), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);
  });

  testWidgets('confirms nothing when the save fails', (tester) async {
    final repository = FakeTaskRepository()..failWrites = true;
    await pump(tester, repository, gym);
    await send(tester, 'Gym on May 11');
    expect(repository.tasks, isEmpty);
    expect(find.text('Task created!'), findsNothing);
    expect(find.text('Answer'), findsOneWidget);
  });

  testWidgets('a saved task whose reload fails is not announced over the error',
      (tester) async {
    final repository = FakeTaskRepository()..failReads = true;
    await pump(tester, repository, gym);
    await send(tester, 'Gym on May 11');
    expect(repository.tasks, hasLength(1));
    expect(find.text('Task created!'), findsNothing);
  });

  testWidgets('a failure gives the message back', (tester) async {
    await pump(tester, FakeTaskRepository(),
        (_) async => throw http.ClientException('offline'));
    await send(tester, 'Gym');
    expect(find.textContaining('Check your connection'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Gym');
  });

  testWidgets('leaving while it answers is safe', (tester) async {
    await pump(tester, FakeTaskRepository(), (request) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return gym(request);
    });
    await tester.enterText(find.byType(TextField), 'Gym');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(AiChatScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
