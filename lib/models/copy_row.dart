import 'dart:convert';

class CopyRow {
  final int id;
  final String lastName;
  final String firstName;
  final String className;
  final String groupName;
  final String versionCode;
  final double score;
  final Map<int, String> answers;
  final String correctedAt;

  CopyRow({
    required this.id,
    required this.lastName,
    required this.firstName,
    required this.className,
    required this.groupName,
    required this.versionCode,
    required this.score,
    required this.answers,
    required this.correctedAt,
  });

  String get fullName => '$lastName $firstName';

  factory CopyRow.fromMap(Map<String, Object?> m) {
    final raw = jsonDecode((m['answers'] as String?) ?? '{}') as Map;
    return CopyRow(
      id: m['id'] as int,
      lastName: (m['last_name'] as String?) ?? '',
      firstName: (m['first_name'] as String?) ?? '',
      className: (m['class_name'] as String?) ?? '',
      groupName: (m['group_name'] as String?) ?? '',
      versionCode: (m['version_code'] as String?) ?? '?',
      score: (m['score'] as num?)?.toDouble() ?? 0,
      answers: {for (final e in raw.entries) int.parse(e.key.toString()): e.value.toString()},
      correctedAt: (m['corrected_at'] as String?) ?? '',
    );
  }
}