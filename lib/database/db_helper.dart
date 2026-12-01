import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DbHelper {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await openDatabase(
      join(await getDatabasesPath(), 'qcm.db'),
      version: 1,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE exams(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL, description TEXT,
          versions_count INTEGER DEFAULT 1,
          shuffle_questions INTEGER DEFAULT 1,
          shuffle_options INTEGER DEFAULT 1)''');
        await d.execute('''CREATE TABLE questions(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          exam_id INTEGER NOT NULL,
          text TEXT NOT NULL,
          option_a TEXT, option_b TEXT, option_c TEXT, option_d TEXT,
          correct TEXT NOT NULL,
          points REAL DEFAULT 1,
          FOREIGN KEY(exam_id) REFERENCES exams(id) ON DELETE CASCADE)''');
        await d.execute('''CREATE TABLE versions(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          exam_id INTEGER NOT NULL,
          code TEXT NOT NULL,
          question_order TEXT NOT NULL,
          option_order TEXT NOT NULL,
          qr_data TEXT NOT NULL,
          FOREIGN KEY(exam_id) REFERENCES exams(id) ON DELETE CASCADE)''');
        await d.execute('''CREATE TABLE students(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          last_name TEXT, first_name TEXT, class_name TEXT, group_name TEXT)''');
        await d.execute('''CREATE TABLE copies(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          student_id INTEGER NOT NULL, version_id INTEGER NOT NULL,
          answers TEXT NOT NULL,
          score REAL, corrected_at TEXT,
          FOREIGN KEY(student_id) REFERENCES students(id),
          FOREIGN KEY(version_id) REFERENCES versions(id))''');
      },
    );
    return _db!;
  }
}