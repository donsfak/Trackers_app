import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/utils.dart';

/// Opens databases written by older versions of the app with the current one.
void main() {
  late Directory dir;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    dir = Directory.systemTemp.createTempSync('trackers');
    await databaseFactory.setDatabasesPath(dir.path);
    TaskDatasource.resetForTest();
  });

  tearDown(() async {
    await (await TaskDatasource().database).close();
    TaskDatasource.resetForTest();
    dir.deleteSync(recursive: true);
  });

  Future<void> writeOld(int version, String date) async {
    final db = await openDatabase(
      join(dir.path, DBKeys.dbName),
      version: version,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE tasks(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT,
        note TEXT, time TEXT, date TEXT, category TEXT, isCompleted INTEGER)'''),
    );
    await db.insert('tasks', {
      'title': 'Old task',
      'note': 'kept',
      'time': '9:00 AM',
      'date': date,
      'category': 'work',
      'isCompleted': 1,
    });
    await db.close();
  }

  for (final (version, date) in [(1, 'Feb 24, 2025'), (2, '2025-02-24')]) {
    test('tasks from version $version survive the upgrade', () async {
      await writeOld(version, date);
      final task = (await TaskDatasource().getAllTasks()).single;
      expect(task.title, 'Old task');
      expect(task.note, 'kept');
      expect(task.date, DateTime(2025, 2, 24));
      expect(task.isCompleted, isTrue);
      expect(task.completedAt, isNull);
    });
  }

  test('a new database keeps the completion date', () async {
    final source = TaskDatasource();
    final at = DateTime(2026, 5, 2, 18, 30);
    final id = await source.addTask(Task(
      title: 'New',
      note: '',
      time: '',
      date: DateTime(2026, 5),
      category: TaskCategories.home,
      isCompleted: true,
      completedAt: at,
    ));
    final task = (await source.getAllTasks()).single;
    expect(task.id, id);
    expect(task.completedAt, at);

    await source.updateTask(task.withCompletedAt(null));
    expect((await source.getAllTasks()).single.completedAt, isNull);
  });
}
