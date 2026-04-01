import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/results_screen.dart';
import 'screens/profile_screen.dart';
import 'widgets/bottom_nav.dart';
import 'models/question.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://bwtavcgfkqoyprahfafd.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ3dGF2Y2dma3FveXByYWhmYWZkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzUwMjY1NTQsImV4cCI6MjA5MDYwMjU1NH0._RhGizQ-r0iujovCkVPZjmct0Rm7oE6pf5IE1-ej-Nc',
  );

  runApp(const SmartQuizApp());
}

class SmartQuizApp extends StatelessWidget {
  const SmartQuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartQuiz AI',
      debugShowCheckedModeBanner: false,
      home: MainScreen(key: MainScreen.navKey),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  _AuthGateState createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: AppTheme.background,
            body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
          );
        }
        
        final session = snapshot.data?.session;
        if (session != null) {
          return MainScreen(key: MainScreen.navKey);
        } else {
          return const AuthScreen();
        }
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  static final GlobalKey<_MainScreenState> navKey = GlobalKey<_MainScreenState>();

  static void switchTab(int index, {String chapterId = '', String title = ''}) {
    navKey.currentState?.updateTab(index, chapterId: chapterId, title: title);
  }

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  String _activeChapterId = '';
  String _activeChapterTitle = '';
  
  // Results data
  double _score = 0;
  int _totalQuestions = 0;
  int _correctAnswers = 0;
  int _wrongAnswers = 0;
  List<Question> _questions = [];
  Map<String, String> _answers = {};

  void updateTab(int index, {
    String chapterId = '', 
    String title = '',
    double score = 0,
    int totalQuestions = 0,
    int correctAnswers = 0,
    int wrongAnswers = 0,
    List<Question> questions = const [],
    Map<String, String> answers = const {},
  }) {
    setState(() {
      _currentIndex = index;
      _activeChapterId = chapterId;
      _activeChapterTitle = title;
      _score = score;
      _totalQuestions = totalQuestions;
      _correctAnswers = correctAnswers;
      _wrongAnswers = wrongAnswers;
      _questions = questions;
      _answers = answers;
    });
  }

  List<Widget> get _screens => [
    const HomeScreen(),
    QuizScreen(
      key: ValueKey('quiz_$_activeChapterId'),
      chapterId: _activeChapterId, 
      chapterTitle: _activeChapterTitle,
    ),
    ResultsScreen(
      key: ValueKey('results_$_activeChapterId'),
      chapterId: _activeChapterId,
      score: _score,
      totalQuestions: _totalQuestions,
      correctAnswers: _correctAnswers,
      wrongAnswers: _wrongAnswers,
      chapterTitle: _activeChapterTitle,
      questions: _questions,
      answers: _answers,
    ),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Ambient Background Blobs
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(
                color: AppTheme.ambientPurple,
                shape: BoxShape.circle,
              ),
            ).animate(onPlay: (controller) => controller.repeat(reverse: true))
             .scale(begin: const Offset(1, 1), end: const Offset(1.2, 1.2), duration: 10.seconds)
             .slide(begin: Offset.zero, end: const Offset(0.1, 0.1)),
          ),
          Positioned(
            bottom: 100,
            left: -150,
            child: Container(
              width: 400,
              height: 400,
              decoration: const BoxDecoration(
                color: AppTheme.ambientBlue,
                shape: BoxShape.circle,
              ),
            ).animate(onPlay: (controller) => controller.repeat(reverse: true))
             .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 15.seconds)
             .slide(begin: Offset.zero, end: const Offset(-0.05, 0.05)),
          ),
          
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomNav(
              currentIndex: _currentIndex,
              onTap: (index) {
                // If they specifically click Quiz Tab but have nothing active
                setState(() => _currentIndex = index);
              },
            ),
          ),
        ],
      ),
    );
  }
}
