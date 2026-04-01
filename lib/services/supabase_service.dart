import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chapter.dart';
import '../models/question.dart';
import '../models/result.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  // -- Auth --
  User? get currentUser => _client.auth.currentUser ?? User(
    id: 'guest-user',
    appMetadata: {},
    userMetadata: {'display_name': 'Guest'},
    aud: '',
    createdAt: DateTime.now().toIso8601String(),
  );
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signUp(String email, String password, String displayName) async {
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {'display_name': displayName},
    );
  }

  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<Map<String, dynamic>?> getProfile(String userId) async {
    if (userId == 'guest-user') return null;
    return await _client.from('profiles').select().eq('user_id', userId).maybeSingle();
  }

  // -- Chapters & Uploads --
  Future<Chapter> uploadChapter(String originalFileName, Uint8List fileBytes, String title, String contentText) async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in');

    // Upload file
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_$originalFileName';
    final filePath = '${user.id}/$fileName';
    
    await _client.storage.from('chapters').uploadBinary(filePath, fileBytes);

    // Insert chapter record
    final data = await _client.from('chapters').insert({
      'user_id': user.id,
      'title': title,
      'file_url': filePath,
      'content_text': contentText.length > 100000 ? contentText.substring(0, 100000) : contentText,
    }).select().single();

    return Chapter.fromJson(data);
  }

  Future<void> deleteChapter(String chapterId) async {
    // Delete file from storage if present
    try {
      final chapterData = await _client.from('chapters').select('file_url').eq('id', chapterId).maybeSingle();
      if (chapterData != null && chapterData['file_url'] != null) {
        await _client.storage.from('chapters').remove([chapterData['file_url']]);
      }
    } catch (_) {}
    
    // Delete dependent records (if CASCADE is not configured)
    try { await _client.from('questions').delete().eq('chapter_id', chapterId); } catch (_) {}
    try { await _client.from('results').delete().eq('chapter_id', chapterId); } catch (_) {}
    
    // Delete chapter record
    await _client.from('chapters').delete().eq('id', chapterId);
  }

  Future<List<Chapter>> getRecentChapters() async {
    final user = currentUser;
    if (user == null) return [];

    final List<dynamic> data = await _client
        .from('chapters')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(5);

    return data.map((json) => Chapter.fromJson(json)).toList();
  }

  // -- Quizzes --
  Future<List<dynamic>> generateQuiz(String title, String contentText, {int? questionCount}) async {
    final response = await _client.functions.invoke(
      'generate-quiz',
      body: {
        'title': title,
        'content': contentText.length > 100000 ? contentText.substring(0, 100000) : contentText,
        'count': questionCount,
      },
    );
    
    final Map<String, dynamic> quizData = response.data;
    final List<dynamic>? questions = quizData['questions'];
    
    if (questions == null || questions.isEmpty) {
      throw Exception("AI couldn't generate questions. Try a different file.");
    }

    return questions;
  }

  Future<List<Question>> getQuestions(String chapterId) async {
    final List<dynamic> data = await _client
        .from('questions')
        .select()
        .eq('chapter_id', chapterId);
        
    return data.map((json) => Question.fromJson(json)).toList();
  }

  // -- Results --
  Future<void> saveResult(QuizResult result) async {
    await _client.from('results').insert(result.toJson()..remove('id')..remove('created_at'));
  }

  Future<List<QuizResult>> getQuizHistory() async {
    final user = currentUser;
    if (user == null || user.id == 'guest-user') return [];

    final List<dynamic> data = await _client
        .from('results')
        .select('*, chapters(title)')
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(20);

    return data.map((json) => QuizResult.fromJson(json)).toList();
  }
}
