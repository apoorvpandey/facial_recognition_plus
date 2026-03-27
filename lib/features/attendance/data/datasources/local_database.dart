import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance_event_model.dart';
import '../models/person_model.dart';

class LocalDatabase {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final directory = await getApplicationDocumentsDirectory();
    final path = p.join(directory.path, 'face_attendance.db');

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE people(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            embedding TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE attendance_logs(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            person_id INTEGER NOT NULL,
            person_name TEXT NOT NULL,
            similarity REAL NOT NULL,
            recognized_at TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<List<PersonModel>> fetchPeople() async {
    final db = await database;
    final rows = await db.query('people', orderBy: 'created_at DESC');

    return rows.map(PersonModel.fromMap).toList();
  }

  Future<PersonModel> insertPerson({
    required String name,
    required List<double> embedding,
  }) async {
    final db = await database;
    final now = DateTime.now();

    final int id = await db.insert('people', {
      'name': name,
      'embedding': PersonModel(
        id: -1,
        name: name,
        embedding: embedding,
        createdAt: now,
      ).toMap()['embedding'],
      'created_at': now.toIso8601String(),
    });

    return PersonModel(
      id: id,
      name: name,
      embedding: embedding,
      createdAt: now,
    );
  }

  Future<void> insertAttendance({
    required int personId,
    required String personName,
    required double similarity,
  }) async {
    final db = await database;
    await db.insert('attendance_logs', {
      'person_id': personId,
      'person_name': personName,
      'similarity': similarity,
      'recognized_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<AttendanceEventModel>> fetchRecentAttendance({
    int limit = 8,
  }) async {
    final db = await database;
    final rows = await db.query(
      'attendance_logs',
      orderBy: 'recognized_at DESC',
      limit: limit,
    );

    return rows.map(AttendanceEventModel.fromMap).toList();
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
