import 'dart:convert';

class ExamVersion {
  int? id;
  int examId;
  String code;                        // A, B, C...
  List<int> questionOrder;            // ids des questions dans l'ordre affiche
  Map<int, List<int>> optionOrder;    // id question -> ordre des 4 propositions
  String qrData;

  ExamVersion({
    this.id,
    required this.examId,
    required this.code,
    required this.questionOrder,
    required this.optionOrder,
    required this.qrData,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'exam_id': examId,
        'code': code,
        'question_order': jsonEncode(questionOrder),
        'option_order':
            jsonEncode(optionOrder.map((k, v) => MapEntry(k.toString(), v))),
        'qr_data': qrData,
      };

  factory ExamVersion.fromMap(Map<String, dynamic> m) {
    final qo = (jsonDecode(m['question_order'] as String) as List)
        .map((e) => e as int)
        .toList();
    final oo = (jsonDecode(m['option_order'] as String) as Map<String, dynamic>)
        .map((k, v) => MapEntry(
            int.parse(k), (v as List).map((e) => e as int).toList()));
    return ExamVersion(
      id: m['id'] as int?,
      examId: m['exam_id'] as int,
      code: m['code'] as String,
      questionOrder: qo,
      optionOrder: oo,
      qrData: m['qr_data'] as String,
    );
  }
}