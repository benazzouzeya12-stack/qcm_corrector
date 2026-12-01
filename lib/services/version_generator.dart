import 'dart:convert';
import 'dart:math';
import '../models/exam.dart';
import '../models/exam_version.dart';
import '../models/question.dart';

/// Une question telle qu'elle apparait dans une version donnee.
class ResolvedQuestion {
  final int position;           // numero affiche (1..n)
  final Question question;
  final List<int> optionOrder;  // optionOrder[j] = index d'origine de la proposition affichee en j
  final String correct;         // bonnes reponses en lettres AFFICHEES, ex: "AC"

  ResolvedQuestion({
    required this.position,
    required this.question,
    required this.optionOrder,
    required this.correct,
  });

  List<String> get options =>
      optionOrder.map((i) => question.options[i]).toList();
}

class VersionGenerator {
  /// Version A = ordre original, les suivantes sont melangees
  /// (selon exam.shuffleQuestions / exam.shuffleOptions).
  static List<ExamVersion> generate(Exam exam, List<Question> questions) {
    final rnd = Random();
    final ids = questions.map((q) => q.id!).toList();
    final seen = <String>{};
    final result = <ExamVersion>[];

    for (var i = 0; i < exam.versionsCount; i++) {
      var qo = List<int>.from(ids);
      var oo = <int, List<int>>{};

      // on essaie d'eviter deux versions strictement identiques
      for (var attempt = 0; attempt < 30; attempt++) {
        qo = List<int>.from(ids);
        oo = {for (final id in ids) id: [0, 1, 2, 3]};
        if (i > 0) {
          if (exam.shuffleQuestions) qo.shuffle(rnd);
          if (exam.shuffleOptions) {
            for (final id in ids) {
              oo[id]!.shuffle(rnd);
            }
          }
        }
        final sig = '${qo.join(',')}|${qo.map((id) => oo[id]!.join()).join(',')}';
        if (seen.add(sig)) break;
      }

      final code = String.fromCharCode(65 + i);
      result.add(ExamVersion(
        examId: exam.id!,
        code: code,
        questionOrder: qo,
        optionOrder: oo,
        qrData: jsonEncode({'e': exam.id, 'v': code}),
      ));
    }
    return result;
  }

  /// Reconstruit la version : questions dans le bon ordre,
  /// propositions melangees et corrige recalcule.
  static List<ResolvedQuestion> resolve(
      ExamVersion v, List<Question> questions) {
    const letters = 'ABCD';
    final byId = {for (final q in questions) q.id!: q};
    final out = <ResolvedQuestion>[];
    var pos = 1;
    for (final id in v.questionOrder) {
      final q = byId[id];
      if (q == null) continue;
      final order = v.optionOrder[id] ?? [0, 1, 2, 3];
      final c = StringBuffer();
      for (var j = 0; j < 4; j++) {
        if (q.correct.contains(letters[order[j]])) c.write(letters[j]);
      }
      out.add(ResolvedQuestion(
        position: pos++,
        question: q,
        optionOrder: order,
        correct: c.toString(),
      ));
    }
    return out;
  }
}