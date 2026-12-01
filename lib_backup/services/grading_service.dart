import 'version_generator.dart';

class GradeResult {
  final double score;
  final double total;
  final int correctCount;
  final int questionCount;
  final List<int> wrongPositions;

  GradeResult({
    required this.score,
    required this.total,
    required this.correctCount,
    required this.questionCount,
    required this.wrongPositions,
  });
}

class GradingService {
  /// Correction stricte "Tout ou Rien" :
  /// une question est juste seulement si les lettres cochees == les bonnes reponses.
  static GradeResult grade(
      List<ResolvedQuestion> items, Map<int, String> answers) {
    double score = 0;
    double total = 0;
    final wrong = <int>[];
    for (final r in items) {
      total += r.question.points;
      final given = (answers[r.position] ?? '').split('')..sort();
      final expected = r.correct.split('')..sort();
      if (given.join() == expected.join()) {
        score += r.question.points;
      } else {
        wrong.add(r.position);
      }
    }
    return GradeResult(
      score: score,
      total: total,
      correctCount: items.length - wrong.length,
      questionCount: items.length,
      wrongPositions: wrong,
    );
  }

  static String fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
}