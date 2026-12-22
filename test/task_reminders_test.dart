import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/task/task.dart';
import 'package:trackers_app/utils/task_categories.dart';
import 'package:trackers_app/utils/task_reminders.dart';

import 'support/fake_task_repository.dart';

final tomorrow = DateTime.now().add(const Duration(days: 1));

Task task(int? id, {String time = '9:00 AM', DateTime? date}) => Task(
      id: id,
      title: 'Same title',
      note: '',
      time: time,
      date: date ?? tomorrow,
      category: TaskCategories.home,
      isCompleted: false,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');

  /// What Android would hold: notification id -> schedule arguments.
  final scheduled = <int, Map<dynamic, dynamic>>{};
  var exactAllowed = true;

  setUp(() {
    tz.initializeTimeZones();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    scheduled.clear();
    exactAllowed = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments;
      switch (call.method) {
        case 'canScheduleExactNotifications':
          return exactAllowed;
        case 'zonedSchedule':
          final mode = args['platformSpecifics']['scheduleMode'] as String;
          if (!exactAllowed && mode.startsWith('exact')) {
            throw PlatformException(code: 'exact_alarms_not_permitted');
          }
          scheduled[args['id'] as int] = args as Map;
        case 'cancel':
          scheduled.remove(args['id']);
        case 'pendingNotificationRequests':
          return [
            for (final id in scheduled.keys) {'id': id},
          ];
      }
      return null;
    });
  });

  Future<TaskNotifier> start(FakeTaskRepository repository) async {
    final container = ProviderContainer(
      overrides: [taskRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(taskProvider.notifier);
    await pumpEventQueue();
    return notifier;
  }

  test('two tasks with the same title each keep their reminder', () async {
    final notifier = await start(FakeTaskRepository());
    await notifier.createTask(task(null));
    await notifier.createTask(task(null, time: '14:30'));
    expect(scheduled.keys, unorderedEquals([1, 2]));
    expect(scheduled[2]!['scheduledDateTime'], isNotNull);
  });

  test('moving, completing, reopening and deleting are followed', () async {
    final notifier = await start(FakeTaskRepository([task(1)]));
    final before = scheduled[1]!['scheduledDateTime'];

    await notifier.updateTask(task(1, time: '5:00 PM'));
    expect(scheduled[1]!['scheduledDateTime'], isNot(before));

    await notifier.updateTask(task(1).copyWith(isCompleted: true));
    expect(scheduled, isEmpty);

    await notifier.updateTask(task(1));
    expect(scheduled.keys, [1]);

    await notifier.deleteTask(task(1));
    expect(scheduled, isEmpty);
  });

  test('a refused exact alarm falls back to an inexact one', () async {
    exactAllowed = false;
    final notifier = await start(FakeTaskRepository());
    await notifier.createTask(task(null));
    expect(scheduled[1]!['platformSpecifics']['scheduleMode'],
        'inexactAllowWhileIdle');
  });

  test('starting replaces stale reminders with one per open task', () async {
    scheduled['Same title'.hashCode] = {};
    await start(
        FakeTaskRepository([task(1), task(2).copyWith(isCompleted: true)]));
    expect(scheduled.keys, [1]);
  });

  test('a failed write leaves the reminder alone', () async {
    final repository = FakeTaskRepository([task(1)]);
    final notifier = await start(repository);
    repository.failWrites = true;
    await notifier.deleteTask(task(1));
    expect(scheduled.keys, [1]);
  });

  test('no reminder for a past or missing time', () {
    final now = DateTime(2026, 5, 1, 12);
    final day = DateTime(2026, 5);
    DateTime? at(String time) =>
        TaskReminders.reminderTime(task(1, time: time, date: day), now: now);
    expect(at('9:00 AM'), isNull);
    expect(at(''), isNull);
    expect(at('2:30 PM'), DateTime(2026, 5, 1, 14, 30));
  });
}
