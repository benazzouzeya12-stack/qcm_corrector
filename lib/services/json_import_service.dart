import 'dart:convert';
import '../models/question.dart';

class ImportResult {
  final List<Question> questions;
  final List<String> errors;
  ImportResult(this.questions, this.errors);
}

class JsonImportService {
  static ImportResult parse(String text, int examId) {
    dynamic data;
    try {
      data = jsonDecode(text.replaceFirst('\uFEFF', ''));
    } catch (_) {
      return ImportResult([], ['Fichier JSON invalide (syntaxe incorrecte).']);
    }
    final list = data is List ? data : (data is Map ? data['questions'] : null);
    if (list is! List || list.isEmpty) {
      return ImportResult([], ['Aucune liste "questions" trouvée dans le fichier.']);
    }

    final errors = <String>[];
    final out = <Question>[];
    for (var i = 0; i < list.length; i++) {
      final n = i + 1;
      final q = list[i];
      if (q is! Map) {
        errors.add('Question $n : format incorrect.');
        continue;
      }
      final text = (q['text'] ?? '').toString().trim();
      if (text.isEmpty) errors.add('Question $n : énoncé manquant.');

      final opts = q['options'];
      List<String> options = [];
      if (opts is! List || opts.length != 4) {
        errors.add('Question $n : il faut exactement 4 propositions.');
      } else {
        options = opts.map((e) => e.toString().trim()).toList();
        if (options.any((o) => o.isEmpty)) {
          errors.add('Question $n : une proposition est vide.');
        }
      }

      final c = q['correct'];
      final letters = <String>{};
      if (c is List) {
        for (final e in c) {
          letters.add(e.toString().trim().toUpperCase());
        }
      } else if (c is String) {
        letters.addAll(c.toUpperCase().split('').where((e) => e.trim().isNotEmpty));
      }
      if (letters.isEmpty || !letters.every((l) => 'ABCD'.contains(l))) {
        errors.add('Question $n : "correct" doit contenir des lettres A, B, C ou D.');
      }

      final pRaw = q['points'] ?? 1;
      final points = pRaw is num ? pRaw.toDouble() : double.tryParse(pRaw.toString());
      if (points == null || points <= 0) {
        errors.add('Question $n : points invalides.');
      }

      if (errors.isEmpty) {
        final sorted = letters.toList()..sort();
        out.add(Question(
          examId: examId,
          text: text,
          options: options,
          correct: sorted.join(),
          points: points!,
        ));
      }
    }
    return errors.isEmpty ? ImportResult(out, []) : ImportResult([], errors);
  }
}