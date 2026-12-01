import '../models/copy_row.dart';
import 'dart:convert';
import '../models/exam.dart';
import '../models/question.dart';
import '../models/exam_version.dart';
import 'db_helper.dart';

class Repository {
  // ---------- EXAMENS ----------
  static Future<List<Exam>> getExams() async {
    final db = await DbHelper.db;
    final rows = await db.query('exams', orderBy: 'id DESC');
    return rows.map(Exam.fromMap).toList();
  }

  static Future<int> saveExam(Exam e) async {
    final db = await DbHelper.db;
    if (e.id == null) {
      final map = e.toMap()..remove('id');
      return db.insert('exams', map);
    }
    await db.update('exams', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
    return e.id!;
  }

  static Future<void> deleteExam(int id) async {
    final db = await DbHelper.db;
    await db.delete('copies', where: 'version_id IN (SELECT id FROM versions WHERE exam_id = ?)', whereArgs: [id]);
    await db.delete('exams', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- QUESTIONS ----------
  static Future<List<Question>> getQuestions(int examId) async {
    final db = await DbHelper.db;
    final rows = await db.query('questions',
        where: 'exam_id = ?', whereArgs: [examId], orderBy: 'id ASC');
    return rows.map(Question.fromMap).toList();
  }

  static Future<void> saveQuestion(Question q) async {
    final db = await DbHelper.db;
    if (q.id == null) {
      final map = q.toMap()..remove('id');
      await db.insert('questions', map);
    } else {
      await db.update('questions', q.toMap(),
          where: 'id = ?', whereArgs: [q.id]);
    }
  }

  static Future<void> deleteQuestion(int id) async {
    final db = await DbHelper.db;
    await db.delete('questions', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- VERSIONS ----------
  static Future<List<ExamVersion>> getVersions(int examId) async {
    final db = await DbHelper.db;
    final rows = await db.query('versions',
        where: 'exam_id = ?', whereArgs: [examId], orderBy: 'code ASC');
    return rows.map(ExamVersion.fromMap).toList();
  }

  static Future<void> replaceVersions(
      int examId, List<ExamVersion> versions) async {
    final db = await DbHelper.db;
    await db.transaction((txn) async {
      await txn.delete('versions', where: 'exam_id = ?', whereArgs: [examId]);
      for (final v in versions) {
        final map = v.toMap()..remove('id');
        await txn.insert('versions', map);
      }
    });
  }
  // ---------- COPIES ----------
  static Future<int> saveCopy({
    required String lastName,
    required String firstName,
    String className = '',
    String groupName = '',
    required int versionId,
    required Map<int, String> answers,
    required double score,
  }) async {
    final db = await DbHelper.db;
    return db.transaction((txn) async {
      final found = await txn.query('students',
          where: 'last_name = ? AND first_name = ? AND class_name = ?',
          whereArgs: [lastName, firstName, className],
          limit: 1);
      final int studentId = found.isNotEmpty
          ? found.first['id'] as int
          : await txn.insert('students', {
              'last_name': lastName,
              'first_name': firstName,
              'class_name': className,
              'group_name': groupName,
            });
      return txn.insert('copies', {
        'student_id': studentId,
        'version_id': versionId,
        'answers': jsonEncode(answers.map((k, v) => MapEntry(k.toString(), v))),
        'score': score,
        'corrected_at': DateTime.now().toIso8601String(),
      });
    });
  }

  static Future<int> countCopies(int examId) async {
    final db = await DbHelper.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM copies c JOIN versions v ON c.version_id = v.id WHERE v.exam_id = ?',
        [examId]);
    return (r.first['n'] as int?) ?? 0;
  }
  static Future<List<CopyRow>> getCopies(int examId) async {
    final db = await DbHelper.db;
    final rows = await db.rawQuery('''
      SELECT c.id, c.score, c.answers, c.corrected_at,
             s.last_name, s.first_name, s.class_name, s.group_name,
             v.code AS version_code
      FROM copies c
      JOIN students s ON s.id = c.student_id
      JOIN versions v ON v.id = c.version_id
      WHERE v.exam_id = ?
      ORDER BY s.last_name, s.first_name
    ''', [examId]);
    return rows.map(CopyRow.fromMap).toList();
  }

  static Future<void> deleteCopy(int id) async {
    final db = await DbHelper.db;
    await db.delete('copies', where: 'id = ?', whereArgs: [id]);
  }}
