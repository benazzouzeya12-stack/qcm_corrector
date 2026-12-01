class Question {
  int? id;
  int examId;
  String text;
  List<String> options; // 4 propositions : A, B, C, D
  String correct;       // ex: "AB"
  double points;

  Question({
    this.id,
    required this.examId,
    required this.text,
    required this.options,
    required this.correct,
    this.points = 1,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'exam_id': examId,
        'text': text,
        'option_a': options[0],
        'option_b': options[1],
        'option_c': options[2],
        'option_d': options[3],
        'correct': correct,
        'points': points,
      };

  factory Question.fromMap(Map<String, dynamic> m) => Question(
        id: m['id'] as int?,
        examId: m['exam_id'] as int,
        text: m['text'] as String,
        options: [
          m['option_a'] as String? ?? '',
          m['option_b'] as String? ?? '',
          m['option_c'] as String? ?? '',
          m['option_d'] as String? ?? '',
        ],
        correct: m['correct'] as String,
        points: (m['points'] as num).toDouble(),
      );
}