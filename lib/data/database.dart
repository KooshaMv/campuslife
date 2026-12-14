import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Local SQLite store (offline-first, no backend). Tables mirror DATABASE_SCHEMA.md.
class AppDatabase {
  AppDatabase._(this.db);
  final Database db;

  static const tables = [
    Semester.table, Course.table, Session.table, Assignment.table, ChecklistItem.table,
    Project.table, ProjectPhase.table, ProjectTask.table, Exam.table, Event.table,
  ];

  static Future<AppDatabase> open() async {
    final path = p.join(await getDatabasesPath(), 'campuslife.db');
    final db = await openDatabase(path, version: 1, onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'), onCreate: _create);
    return AppDatabase._(db);
  }

  static const _schema = [
    'CREATE TABLE semesters(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, '
        'start_date INTEGER NOT NULL, end_date INTEGER NOT NULL, is_archived INTEGER NOT NULL DEFAULT 0, gpa REAL)',
    'CREATE TABLE courses(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'semester_id INTEGER NOT NULL REFERENCES semesters(id) ON DELETE CASCADE, title TEXT NOT NULL, code TEXT NOT NULL, '
        'instructor TEXT NOT NULL, credits INTEGER NOT NULL DEFAULT 3, color INTEGER NOT NULL, room TEXT, topic TEXT)',
    'CREATE TABLE timetable_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE, day INTEGER NOT NULL, '
        'start_time TEXT NOT NULL, end_time TEXT NOT NULL, room TEXT)',
    'CREATE TABLE assignments(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE, title TEXT NOT NULL, description TEXT, '
        'assigned_at INTEGER NOT NULL, original_due INTEGER NOT NULL, extended_due INTEGER, extension_note TEXT, '
        'is_completed INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE checklist_items(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'assignment_id INTEGER NOT NULL REFERENCES assignments(id) ON DELETE CASCADE, title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE projects(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE, title TEXT NOT NULL, description TEXT, deadline INTEGER NOT NULL)',
    'CREATE TABLE project_phases(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE, title TEXT NOT NULL, order_index INTEGER NOT NULL, deadline INTEGER NOT NULL)',
    'CREATE TABLE project_tasks(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'phase_id INTEGER NOT NULL REFERENCES project_phases(id) ON DELETE CASCADE, title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE exams(id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE, title TEXT NOT NULL, type INTEGER NOT NULL, '
        'exam_date INTEGER NOT NULL, room TEXT, topics TEXT, readiness INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE events(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, description TEXT, location TEXT, '
        'event_date INTEGER NOT NULL, category INTEGER NOT NULL DEFAULT 5, reminder_minutes INTEGER)',
  ];

  static Future<void> _create(Database db, int version) async {
    final b = db.batch();
    for (final sql in _schema) {
      b.execute(sql);
    }
    await b.commit(noResult: true);
  }

  Future<List<Map<String, Object?>>> all(String table) => db.query(table, orderBy: 'id');

  Future<int> insert(String table, Map<String, Object?> row) {
    final r = Map<String, Object?>.from(row)..remove('id');
    return db.insert(table, r);
  }

  Future<void> update(String table, Map<String, Object?> row) =>
      db.update(table, row, where: 'id = ?', whereArgs: [row['id']]);

  Future<void> delete(String table, int id) => db.delete(table, where: 'id = ?', whereArgs: [id]);

  /// Whole database as a JSON-ready map (backup).
  Future<Map<String, Object?>> export() async => {for (final t in tables) t: await all(t)};

  /// Replaces every table with [data] (restore), in one transaction.
  Future<void> restore(Map<String, dynamic> data) async {
    await db.transaction((tx) async {
      for (final t in tables.reversed) {
        await tx.delete(t);
      }
      for (final t in tables) {
        for (final row in (data[t] as List? ?? const [])) {
          await tx.insert(t, Map<String, Object?>.from(row as Map));
        }
      }
    });
  }

  Future<bool> get isEmpty async => (await db.query(Semester.table, limit: 1)).isEmpty;
}
