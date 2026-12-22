import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/utils/helpers.dart';
import 'package:trackers_app/utils/task_categories.dart';

/// What the model made of a request.
sealed class DraftResult {
  const DraftResult();
}

/// A task to show the user, not yet saved.
class Draft extends DraftResult {
  const Draft(this.task);
  final Task task;
}

/// The model answered instead of producing a task, or produced nothing usable.
class NoDraft extends DraftResult {
  const NoDraft(this.message);
  final String message;
}

/// Reads the model's reply defensively: small models add text around the
/// JSON, think aloud, or get a field wrong.
abstract final class TaskDraftParser {
  static const _unreadable =
      'I could not turn that into a task. Try with a title and a day.';

  static DraftResult parse(String reply, {required DateTime today}) {
    final json = _object(reply);
    if (json == null) return const NoDraft(_unreadable);

    final error = json['error'];
    if (error is String && error.trim().isNotEmpty) return NoDraft(error);

    final title = _string(json['title']);
    if (title.isEmpty) return const NoDraft(_unreadable);

    final day = DateUtils.dateOnly(today);
    final date = DateTime.tryParse(_string(json['date']));
    // A date in the past is a misread more often than a real request.
    final when =
        date == null || date.isBefore(day) ? day : DateUtils.dateOnly(date);
    final time = Helpers.stringToTimeOfDay(_string(json['time']));

    return Draft(
      Task(
        title: title,
        note: _string(json['note']),
        time: time == null ? '' : Helpers.timeToString(time),
        date: when,
        category: TaskCategories.values
                .asNameMap()[_string(json['category']).toLowerCase()] ??
            TaskCategories.personal,
        isCompleted: false,
      ),
    );
  }

  /// The first JSON object in [reply], once any reasoning is removed.
  static Map<String, dynamic>? _object(String reply) {
    final text = reply.replaceAll(
      RegExp(r'<think>.*?</think>', dotAll: true),
      '',
    );
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    try {
      final decoded = jsonDecode(text.substring(start, end + 1));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static String _string(Object? value) => value is String ? value.trim() : '';
}
