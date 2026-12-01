class Exam {
  int? id;
  String title;
  String description;
  int versionsCount;
  bool shuffleQuestions;
  bool shuffleOptions;

  Exam({
    this.id,
    required this.title,
    this.description = '',
    this.versionsCount = 1,
    this.shuffleQuestions = true,
    this.shuffleOptions = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'versions_count': versionsCount,
        'shuffle_questions': shuffleQuestions ? 1 : 0,
        'shuffle_options': shuffleOptions ? 1 : 0,
      };

  factory Exam.fromMap(Map<String, dynamic> m) => Exam(
        id: m['id'] as int?,
        title: m['title'] as String,
        description: (m['description'] ?? '') as String,
        versionsCount: m['versions_count'] as int,
        shuffleQuestions: m['shuffle_questions'] == 1,
        shuffleOptions: m['shuffle_options'] == 1,
      );
}