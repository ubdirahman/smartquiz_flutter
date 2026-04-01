import 'package:localstore/localstore.dart';
import '../models/chapter.dart';
import '../models/question.dart';
import '../models/result.dart';

class LocalstoreService {
  final _db = Localstore.instance;

  // -- Chapters --
  Future<Chapter> saveChapter(String userId, String title, String contentText) async {
    final id = _db.collection('chapters').doc().id;
    final chapter = Chapter(
      id: id,
      userId: userId,
      title: title,
      fileUrl: null, // Not saving file url locally
      contentText: contentText,
      createdAt: DateTime.now(),
    );

    await _db.collection('chapters').doc(id).set(chapter.toJson());
    return chapter;
  }

  Future<List<Chapter>> getRecentChapters(String userId) async {
    final items = await _db.collection('chapters').get();
    if (items == null) return [];

    final List<Chapter> chapters = [];
    items.forEach((key, value) {
      final ch = Chapter.fromJson(value);
      if (ch.userId == userId) {
        chapters.add(ch);
      }
    });

    // Sort by createdAt descending
    chapters.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return chapters.take(10).toList();
  }

  Future<void> deleteChapter(String chapterId) async {
    // Delete chapter
    await _db.collection('chapters').doc(chapterId).delete();

    // Delete associated questions
    final questions = await _db.collection('questions').get();
    if (questions != null) {
      questions.forEach((key, value) {
        if (value['chapter_id'] == chapterId) {
          _db.collection('questions').doc(value['id']).delete();
        }
      });
    }

    // Delete associated results
    final results = await _db.collection('results').get();
    if (results != null) {
      results.forEach((key, value) {
        if (value['chapter_id'] == chapterId) {
          _db.collection('results').doc(value['id']).delete();
        }
      });
    }
  }

  // -- Questions --
  Future<void> saveQuestions(String chapterId, List<dynamic> rawQuestions) async {
    for (var q in rawQuestions) {
      final id = _db.collection('questions').doc().id;
      final question = Question(
        id: id,
        chapterId: chapterId,
        type: q['type'],
        question: q['question'],
        options: q['options'] != null ? List<String>.from(q['options']) : null,
        correctAnswer: q['correct_answer'],
        createdAt: DateTime.now(),
      );
      await _db.collection('questions').doc(id).set(question.toJson());
    }
  }

  Future<List<Question>> getQuestions(String chapterId) async {
    final items = await _db.collection('questions').get();
    if (items == null) return [];

    final List<Question> questions = [];
    items.forEach((key, value) {
      final q = Question.fromJson(value);
      if (q.chapterId == chapterId) {
        questions.add(q);
      }
    });

    return questions;
  }

  // -- Results --
  Future<void> saveResult(QuizResult result) async {
    final id = _db.collection('results').doc().id;
    final localResult = QuizResult(
      id: id,
      userId: result.userId,
      chapterId: result.chapterId,
      score: result.score,
      totalQuestions: result.totalQuestions,
      correctAnswers: result.correctAnswers,
      wrongAnswers: result.wrongAnswers,
      createdAt: DateTime.now(),
      chapterTitle: result.chapterTitle,
    );
    await _db.collection('results').doc(id).set(localResult.toJson());
  }

  Future<List<QuizResult>> getQuizHistory(String userId) async {
    final items = await _db.collection('results').get();
    if (items == null) return [];

    final List<QuizResult> results = [];
    items.forEach((key, value) {
      final r = QuizResult.fromJson(value);
      if (r.userId == userId) {
        results.add(r);
      }
    });

    results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return results.take(20).toList();
  }
}
