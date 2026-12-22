import 'package:clock/clock.dart';
import 'package:intl/intl.dart';
import 'package:trackers_app/data/assistant/gemini_client.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/utils.dart';

typedef AssistantReply = ({String text, List<Task> created});

/// A conversation that can create tasks.
class TaskAssistant {
  TaskAssistant({required this.client, required this.createTask});

  /// Stops a model that would call functions forever.
  static const _maxRounds = 5;

  static final _date = DateFormat('yyyy-MM-dd');

  static final _createTask = {
    'name': 'createTask',
    'description': 'Creates one task. Call it once per task.',
    'parameters': {
      'type': 'OBJECT',
      'properties': {
        'title': {'type': 'STRING', 'description': 'Short title of the task.'},
        'note': {'type': 'STRING', 'description': 'Details, if any.'},
        'date': {'type': 'STRING', 'description': 'Day, as YYYY-MM-DD.'},
        'time': {
          'type': 'STRING',
          'description':
              '24-hour time, as HH:mm. Omit it when the user gave none.',
        },
        'category': {
          'type': 'STRING',
          'enum': [for (final c in TaskCategories.values) c.name],
        },
      },
      'required': ['title', 'date', 'category'],
    },
  };

  final GeminiClient client;

  /// Saves a task. Resolves to false when it could not be saved.
  final Future<bool> Function(Task task) createTask;

  final List<Map<String, dynamic>> _contents = [];

  /// Throws an [AssistantException] when nothing was done: [message] can then
  /// be sent again.
  Future<AssistantReply> send(String message) async {
    final start = _contents.length;
    final created = <Task>[];
    var someFailed = false;
    _contents.add(_text('user', message));

    try {
      for (var round = 0; round < _maxRounds; round++) {
        final content = await client.generate(
          instructions: _instructions,
          contents: _contents,
          functions: [_createTask],
        );
        _contents.add(content);

        final parts = [
          for (final part in content['parts'] as List)
            if (part is Map<String, dynamic>) part,
        ];
        final calls = [
          for (final part in parts)
            if (part['functionCall'] case final Map<String, dynamic> call) call,
        ];
        if (calls.isEmpty) {
          final text = [
            for (final part in parts)
              if (part['thought'] != true && part['text'] is String)
                part['text'] as String,
          ].join().trim();
          if (text.isNotEmpty) return (text: text, created: created);
          break;
        }

        // Every call of a turn is answered in one turn, in the same order.
        final responses = <Map<String, dynamic>>[];
        for (final call in calls) {
          final result = await _run(call, created);
          someFailed |= result.containsKey('error');
          responses.add({
            'functionResponse': {
              if (call['id'] != null) 'id': call['id'],
              'name': call['name'],
              'response': result,
            },
          });
        }
        _contents.add({'role': 'user', 'parts': responses});
      }
      throw const AssistantException(
          'The assistant had no answer. Try to word it differently.');
    } on AssistantException {
      _contents.removeRange(start, _contents.length);
      if (created.isEmpty) rethrow;
      // The tasks exist: failing here would invite the user to create them
      // again. The model must know about them too.
      final text = 'Created: ${created.map((t) => t.title).join(', ')}.'
          '${someFailed ? ' Something else could not be created.' : ''}';
      _contents
        ..add(_text('user', message))
        ..add(_text('model', text));
      return (text: text, created: created);
    }
  }

  Future<Map<String, dynamic>> _run(
    Map<String, dynamic> call,
    List<Task> created,
  ) async {
    if (call['name'] != 'createTask') return {'error': 'Unknown function.'};
    final args = call['args'];
    final Task task;
    try {
      task = _parse(args is Map<String, dynamic> ? args : const {});
    } on FormatException catch (e) {
      return {'error': e.message};
    }
    if (!await createTask(task)) {
      return {'error': 'The task could not be saved.'};
    }
    created.add(task);
    return {'result': 'The task was created.'};
  }

  static Task _parse(Map<String, dynamic> args) {
    String read(String name) => switch (args[name]) {
          final String value => value.trim(),
          _ => '',
        };

    final title = read('title');
    if (title.isEmpty) throw const FormatException('The title is missing.');

    final DateTime date;
    try {
      date = _date.parseStrict(read('date'));
    } on FormatException {
      throw const FormatException('The date must be a day, as YYYY-MM-DD.');
    }
    if (date.isBefore(Helpers.firstDate) || date.isAfter(Helpers.lastDate)) {
      throw const FormatException('The date is out of range.');
    }

    final rawTime = read('time');
    final time = Helpers.stringToTimeOfDay(rawTime);
    if (rawTime.isNotEmpty && time == null) {
      throw const FormatException('The time must be HH:mm.');
    }

    return Task(
      title: title,
      note: read('note'),
      date: date,
      time: time == null ? '' : Helpers.timeToString(time),
      category: TaskCategoriesExtension.stringToCategory(read('category')),
      isCompleted: false,
    );
  }

  /// Rebuilt for every request: the conversation may last past midnight.
  static String get _instructions {
    final now = clock.now();
    return 'You help the user of a to-do app create tasks. '
        'It is ${DateFormat('EEEE', 'en_US').format(now)} '
        '${_date.format(now)}, '
        '${DateFormat('HH:mm').format(now)}, for the user. '
        'Work out relative dates such as "tomorrow" from it. '
        'Without a day, use today. '
        'Say that a task was created only if createTask returned a result; '
        'if it returned an error, say what went wrong. '
        'You cannot read, change or delete tasks. '
        "Answer briefly, in the user's language.";
  }

  static Map<String, dynamic> _text(String role, String text) => {
        'role': role,
        'parts': [
          {'text': text},
        ],
      };
}
