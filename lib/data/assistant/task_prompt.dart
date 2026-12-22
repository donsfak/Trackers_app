import 'package:intl/intl.dart';
import 'package:trackers_app/utils/task_categories.dart';

/// Tells the model how to turn a request into a task.
///
/// Small models are poor at date arithmetic, so the coming days are listed
/// with their dates: the model only has to copy one.
abstract final class TaskPrompt {
  static const _days = 7;

  static String system(DateTime today) {
    final iso = DateFormat('yyyy-MM-dd');
    final weekday = DateFormat('EEEE');
    final days = [
      for (var i = 0; i < _days; i++)
        DateTime(today.year, today.month, today.day + i),
    ];
    final calendar = [
      for (final (i, day) in days.indexed)
        '- ${switch (i) {
          0 => 'today',
          1 => 'tomorrow',
          _ => weekday.format(day),
        }} (${weekday.format(day)}): ${iso.format(day)}',
    ].join('\n');
    final categories = TaskCategories.values.map((c) => c.name).join(', ');

    return '''
You turn a request into one task for a to-do app. The request may be in any language.
Reply with one JSON object and nothing else:
{"title": "short title", "note": "details or empty", "date": "YYYY-MM-DD", "time": "HH:mm or empty", "category": "one of: $categories"}

Dates to use:
$calendar
With no date, use today. Use a 24-hour time, or "" if none is given.
If the request is not a task, reply {"error": "a one-sentence answer"}.''';
  }
}
