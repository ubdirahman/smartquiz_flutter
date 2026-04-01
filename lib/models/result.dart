class QuizResult {
  final String id;
  final String userId;
  final String chapterId;
  final double score;
  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;
  final DateTime createdAt;
  final String? chapterTitle; // Joined from Chapters table

  QuizResult({
    required this.id,
    required this.userId,
    required this.chapterId,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.createdAt,
    this.chapterTitle,
  });

  factory QuizResult.fromJson(Map<String, dynamic> json) {
    String? title;
    if (json['chapters'] != null && json['chapters'] is Map) {
      title = json['chapters']['title'];
    }

    return QuizResult(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      chapterId: json['chapter_id'] ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      totalQuestions: json['total_questions'] as int? ?? 0,
      correctAnswers: json['correct_answers'] as int? ?? 0,
      wrongAnswers: json['wrong_answers'] as int? ?? 0,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      chapterTitle: title,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'chapter_id': chapterId,
      'score': score,
      'total_questions': totalQuestions,
      'correct_answers': correctAnswers,
      'wrong_answers': wrongAnswers,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
