class Question {
  final String id;
  final String chapterId;
  final String type; // 'mcq', 'tf', 'text'
  final String question;
  final List<String>? options;
  final String correctAnswer;
  final DateTime createdAt;

  Question({
    required this.id,
    required this.chapterId,
    required this.type,
    required this.question,
    this.options,
    required this.correctAnswer,
    required this.createdAt,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    List<String>? parsedOptions;
    if (json['options'] != null) {
      if (json['options'] is List) {
        parsedOptions = List<String>.from(json['options'].map((e) => e.toString()));
      }
    }
    return Question(
      id: json['id'] ?? '',
      chapterId: json['chapter_id'] ?? '',
      type: json['type'] ?? '',
      question: json['question'] ?? '',
      options: parsedOptions,
      correctAnswer: json['correct_answer'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chapter_id': chapterId,
      'type': type,
      'question': question,
      'options': options,
      'correct_answer': correctAnswer,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
