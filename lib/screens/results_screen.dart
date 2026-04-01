import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../models/question.dart';
import '../services/pdf_service.dart';

class ResultsScreen extends StatelessWidget {
  final String chapterId;
  final double score;
  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;
  final String chapterTitle;
  final List<Question> questions;
  final Map<String, String> answers;

  const ResultsScreen({
    Key? key,
    required this.chapterId,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.chapterTitle,
    required this.questions,
    required this.answers,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color scoreColor = score >= 70 ? AppTheme.success : score >= 50 ? AppTheme.warning : AppTheme.destructive;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Quiz Results',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.foreground,
                ),
              ).animate().fadeIn(),
              
              const SizedBox(height: 24),
              
              // Score Card
              GlassCard(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Text(
                      '${score.round()}%',
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                        color: scoreColor,
                      ),
                    ).animate().scale(delay: 200.ms, curve: Curves.easeOutBack),
                    const SizedBox(height: 8),
                    Text(
                      chapterTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppTheme.mutedForeground,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _StatBadge(
                          count: correctAnswers,
                          label: 'Correct',
                          color: AppTheme.success,
                          icon: Icons.check_circle,
                        ),
                        _StatBadge(
                          count: wrongAnswers,
                          label: 'Wrong',
                          color: AppTheme.destructive,
                          icon: Icons.cancel,
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().slideY(begin: 0.2, delay: 100.ms).fadeIn(),
              
              const SizedBox(height: 24),
              
              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Generating PDF report...')),
                        );
                        
                        try {
                          await PdfService.generateAndDownload(
                            chapterTitle: chapterTitle,
                            score: score,
                            totalQuestions: totalQuestions,
                            correctAnswers: correctAnswers,
                            wrongAnswers: wrongAnswers,
                            questions: questions,
                            answers: answers,
                          );
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to generate PDF: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('Report'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        foregroundColor: AppTheme.foreground,
                        side: const BorderSide(color: AppTheme.border),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                      icon: const Icon(Icons.home, size: 18),
                      label: const Text('Home'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppTheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 400.ms),
              
              const SizedBox(height: 32),
              
              // Review Answers
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'REVIEW ANSWERS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedForeground,
                    letterSpacing: 1.2,
                  ),
                ),
              ).animate().fadeIn(delay: 600.ms),
              const SizedBox(height: 12),
              
              ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: questions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final q = questions[index];
                  final userAnswer = answers[q.id];
                  
                  bool isCorrect = false;
                  if (q.type == 'text') {
                    isCorrect = userAnswer != null && userAnswer.toLowerCase().contains(q.correctAnswer.toLowerCase().substring(0, q.correctAnswer.length > 20 ? 20 : q.correctAnswer.length));
                  } else {
                    isCorrect = userAnswer == q.correctAnswer;
                  }
                  
                  return GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isCorrect ? AppTheme.success.withOpacity(0.1) : AppTheme.destructive.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isCorrect ? Icons.check_circle : Icons.cancel,
                            size: 16,
                            color: isCorrect ? AppTheme.success : AppTheme.destructive,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${index + 1}. ${q.question}',
                                style: const TextStyle(fontWeight: FontWeight.w500, color: AppTheme.foreground),
                              ),
                              const SizedBox(height: 4),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 12, color: AppTheme.mutedForeground),
                                  children: [
                                    const TextSpan(text: 'Your answer: '),
                                    TextSpan(
                                      text: userAnswer ?? 'Not answered',
                                      style: TextStyle(color: isCorrect ? AppTheme.success : AppTheme.destructive),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isCorrect) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Correct: ${q.correctAnswer}',
                                  style: const TextStyle(fontSize: 12, color: AppTheme.success),
                                ),
                              ]
                            ],
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: Duration(milliseconds: 700 + (index * 50)));
                },
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  final IconData icon;

  const _StatBadge({
    required this.count,
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          count.toString(),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.foreground),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.mutedForeground),
        ),
      ],
    );
  }
}
