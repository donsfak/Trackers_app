import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/utils.dart';

Task at(String time) => Task(
      title: time,
      note: '',
      time: time,
      date: DateTime(2026),
      category: TaskCategories.home,
      isCompleted: false,
    );

void main() {
  test('stringToTimeOfDay reads what timeToString writes', () {
    for (var hour = 0; hour < 24; hour++) {
      final time = TimeOfDay(hour: hour, minute: 5);
      expect(Helpers.stringToTimeOfDay(Helpers.timeToString(time)), time);
    }
  });

  test('stringToTimeOfDay reads a plain space and 24-hour times', () {
    expect(Helpers.stringToTimeOfDay('9:05 PM'),
        const TimeOfDay(hour: 21, minute: 5));
    expect(Helpers.stringToTimeOfDay('14:30'),
        const TimeOfDay(hour: 14, minute: 30));
  });

  test('stringToTimeOfDay rejects what is not a time', () {
    for (final text in ['', 'soon', '25:00', '13:00 PM', '10:75']) {
      expect(Helpers.stringToTimeOfDay(text), isNull, reason: text);
    }
  });

  test('compareByTime is chronological, tasks without a time last', () {
    final tasks = ['', '10:00 AM', '7:30 PM', '9:00 AM'].map(at).toList()
      ..sort(Helpers.compareByTime);
    expect(tasks.map((t) => t.time), ['9:00 AM', '10:00 AM', '7:30 PM', '']);
  });
}
