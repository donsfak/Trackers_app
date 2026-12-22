import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/data/assistant/task_draft_parser.dart';
import 'package:trackers_app/data/assistant/task_prompt.dart';
import 'package:trackers_app/utils/utils.dart';

void main() {
  final today = DateTime(2026, 12, 22, 10, 30);

  Draft draft(String reply) =>
      TaskDraftParser.parse(reply, today: today) as Draft;

  test('reads a task wrapped in text and reasoning', () {
    final task = draft('''
<think>The user wants groceries tomorrow.</think>
Sure! {"title": "Buy rice", "note": "", "date": "2026-12-23",
"time": "18:30", "category": "Shopping"} Hope it helps.''').task;
    expect(task.title, 'Buy rice');
    expect(task.date, DateTime(2026, 12, 23));
    expect(Helpers.stringToTimeOfDay(task.time)?.hour, 18);
    expect(task.category, TaskCategories.shopping);
    expect(task.isCompleted, isFalse);
  });

  test('falls back on safe values for what it cannot read', () {
    final task = draft(
      '{"title": "Call mum", "date": "2025-01-01", "time": "soon", '
      '"category": "family"}',
    ).task;
    expect(task.date, DateTime(2026, 12, 22), reason: 'past date -> today');
    expect(task.time, '');
    expect(task.category, TaskCategories.personal);
    expect(task.note, '');
  });

  test('passes on an answer that is not a task', () {
    final result = TaskDraftParser.parse(
      '{"error": "I can only create tasks."}',
      today: today,
    );
    expect((result as NoDraft).message, 'I can only create tasks.');
  });

  test('refuses a reply with no title or no JSON', () {
    for (final reply in ['', 'Hello!', '{"title": ""}', '{not json}', '[1]']) {
      expect(TaskDraftParser.parse(reply, today: today), isA<NoDraft>(),
          reason: reply);
    }
  });

  test('the prompt lists the coming days with their dates', () {
    final prompt = TaskPrompt.system(today);
    expect(prompt, contains('today (Tuesday): 2026-12-22'));
    expect(prompt, contains('tomorrow (Wednesday): 2026-12-23'));
    expect(prompt, contains('Monday (Monday): 2026-12-28'));
    expect(prompt, isNot(contains('2026-12-29')));
    expect(prompt, contains('shopping'));
  });
}
