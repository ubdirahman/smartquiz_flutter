class Chapter {
  final String id;
  final String userId;
  final String title;
  final String? fileUrl;
  final String? contentText;
  final DateTime createdAt;

  Chapter({
    required this.id,
    required this.userId,
    required this.title,
    this.fileUrl,
    this.contentText,
    required this.createdAt,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      fileUrl: json['file_url'],
      contentText: json['content_text'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'file_url': fileUrl,
      'content_text': contentText,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
