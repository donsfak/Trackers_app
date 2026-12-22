import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackers_app/data/assistant/gemini_client.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/assistant/task_assistant.dart';
import 'package:trackers_app/utils/utils.dart';

http.Response turn(List<Map<String, dynamic>> parts) => http.Response.bytes(
      utf8.encode(jsonEncode({
        'candidates': [
          {
            'content': {'role': 'model', 'parts': parts},
          },
        ],
      })),
      200,
    );

Map<String, dynamic> call(Map<String, dynamic> args, {String id = 'a'}) => {
      'functionCall': {'id': id, 'name': 'createTask', 'args': args},
      'thoughtSignature': 'sig-$id',
    };

void main() {
  late List<Map<String, dynamic>> requests;
  late List<Task> saved;

  TaskAssistant assistant(List<http.Response> answers, {bool saves = true}) {
    requests = [];
    saved = [];
    return TaskAssistant(
      client: GeminiClient(
        apiKey: 'key',
        model: 'some-model',
        client: MockClient((request) async {
          expect(request.headers['x-goog-api-key'], 'key');
          expect(request.url.toString(), isNot(contains('key')));
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          return answers[requests.length - 1];
        }),
      ),
      createTask: (task) async {
        if (saves) saved.add(task);
        return saves;
      },
    );
  }

  List<dynamic> lastParts() =>
      (requests.last['contents'] as List).last['parts'];

  Matcher fails(String text) => throwsA(isA<AssistantException>()
      .having((e) => e.message, 'message', contains(text)));

  const gym = {
    'title': 'Gym',
    'date': '2026-05-11',
    'time': '14:30',
    'category': 'sport',
  };

  test('creates the task, then hands the call back untouched', () async {
    final chat = assistant([
      turn([call(gym)]),
      turn([
        {'text': 'secret', 'thought': true},
        {'text': 'C’est créé.'},
      ]),
    ]);
    final reply = await withClock(
      Clock.fixed(DateTime(2026, 5, 10, 9)),
      () => chat.send('Gym demain à 14h30'),
    );

    expect(reply.text, 'C’est créé.');
    expect(reply.created, saved);
    expect(saved.single.date, DateTime(2026, 5, 11));
    expect(saved.single.category, TaskCategories.sport);
    expect(Helpers.stringToTimeOfDay(saved.single.time)?.hour, 14);

    expect(jsonEncode(requests.first['systemInstruction']),
        contains('Sunday 2026-05-10'));
    expect(requests.last['contents'][1]['parts'], [call(gym)]);
    expect(lastParts().single['functionResponse'], {
      'id': 'a',
      'name': 'createTask',
      'response': {'result': 'The task was created.'},
    });
  });

  test('answers several calls in one turn, in order', () async {
    final chat = assistant([
      turn([
        call(gym),
        call({...gym, 'title': 'Run'}, id: 'b')
      ]),
      turn([
        {'text': 'Done'},
      ]),
    ]);
    final reply = await chat.send('Gym and run');
    expect(reply.created.map((t) => t.title), ['Gym', 'Run']);
    expect(lastParts().map((p) => p['functionResponse']['id']), ['a', 'b']);
  });

  test('a time is optional', () async {
    final chat = assistant([
      turn([
        call({...gym}..remove('time'))
      ]),
      turn([
        {'text': 'Done'},
      ]),
    ]);
    await chat.send('Gym');
    expect(saved.single.time, '');
  });

  test('tells the model when the task was not saved', () async {
    final chat = assistant(saves: false, [
      turn([call(gym)]),
      turn([
        {'text': 'It failed'},
      ]),
    ]);
    final reply = await chat.send('Gym');
    expect(reply.created, isEmpty);
    expect(lastParts().single['functionResponse']['response'],
        {'error': 'The task could not be saved.'});
  });

  for (final bad in [
    {...gym, 'title': ' '},
    {...gym, 'date': '2026-02-31'},
    {...gym, 'date': 'tomorrow'},
    {...gym, 'date': '1999-01-01'},
    {...gym, 'time': '25:00'},
  ]) {
    test('refuses $bad', () async {
      final chat = assistant([
        turn([call(bad)]),
        turn([
          {'text': 'Which day?'},
        ]),
      ]);
      await chat.send('Gym');
      expect(saved, isEmpty);
      expect(lastParts().single['functionResponse']['response'],
          contains('error'));
    });
  }

  test('a failure after a task was created is not reported as one', () async {
    final chat = assistant([
      turn([call(gym)]),
      http.Response('{}', 503),
      turn([
        {'text': 'Hello'},
      ]),
    ]);
    final reply = await chat.send('Gym');
    expect(reply.text, 'Created: Gym.');
    expect(reply.created, hasLength(1));

    await chat.send('Hi');
    expect((requests.last['contents'] as List).map((c) => c['role']),
        ['user', 'model', 'user']);
  });

  test('a cut-off answer still tells what was not created', () async {
    final chat = assistant([
      turn([
        call(gym),
        call({...gym, 'title': 'Run', 'date': 'never'}, id: 'b'),
      ]),
      http.Response('{}', 503),
    ]);
    final reply = await chat.send('Gym and run');
    expect(reply.text, 'Created: Gym. Something else could not be created.');
  });

  test('a failed message leaves no trace in the conversation', () async {
    final chat = assistant([
      http.Response('{}', 429),
      turn([
        {'text': 'Hello'},
      ]),
    ]);
    await expectLater(chat.send('Hi'), fails('usage limit'));
    await chat.send('Hi');
    expect(requests.last['contents'], hasLength(1));
  });

  test('stops a model that never answers', () async {
    final chat = assistant([
      for (var i = 0; i < 9; i++)
        turn([
          call({...gym, 'date': 'never'})
        ]),
    ]);
    await expectLater(chat.send('Gym'), fails('no answer'));
    expect(requests, hasLength(5));
  });

  test('explains each failure', () async {
    const invalid = '{"error":{"details":[{"reason":"API_KEY_INVALID"}]}}';
    await expectLater(
        assistant([http.Response(invalid, 400)]).send('a'), fails('not valid'));
    await expectLater(
        assistant([http.Response('{}', 404)]).send('a'), fails('some-model'));
    await expectLater(assistant([http.Response('<html>', 502)]).send('a'),
        fails('unavailable'));
    await expectLater(
        assistant([http.Response('{"promptFeedback":{}}', 200)]).send('a'),
        fails('no answer'));

    final offline = GeminiClient(
      apiKey: 'key',
      model: 'm',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(
        offline.generate(instructions: '', contents: [], functions: []),
        fails('connection'));
  });
}
