import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/question.dart';

class PdfService {
  static Future<void> generateAndDownload({
    required String chapterTitle,
    required double score,
    required int totalQuestions,
    required int correctAnswers,
    required int wrongAnswers,
    required List<Question> questions,
    required Map<String, String> answers,
  }) async {
    final pdf = pw.Document();
    final date = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    // Load fonts for better Unicode support
    final fontRegular = await PdfGoogleFonts.nunitoRegular();
    final fontBold = await PdfGoogleFonts.nunitoBold();
    
    final theme = pw.ThemeData.withFont(
      base: fontRegular,
      bold: fontBold,
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          theme: theme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
        ),
        build: (context) => [
          // Header
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('SmartQuiz AI - Result Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text(date, style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          ),
          
          pw.SizedBox(height: 20),
          
          // Summary Section
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Chapter: $chapterTitle', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStat('Score', '${score.round()}%'),
                    _buildStat('Total', totalQuestions.toString()),
                    _buildStat('Correct', correctAnswers.toString(), color: PdfColors.green),
                    _buildStat('Wrong', wrongAnswers.toString(), color: PdfColors.red),
                  ],
                ),
              ],
            ),
          ),
          
          pw.SizedBox(height: 30),
          
          // Questions List
          pw.Text('Review Answers', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          
          ...questions.asMap().entries.map((entry) {
            final index = entry.key;
            final q = entry.value;
            final userAnswer = answers[q.id] ?? 'Not answered';
            final bool isCorrect;
            
            if (q.type == 'text') {
              isCorrect = userAnswer.toLowerCase().contains(q.correctAnswer.toLowerCase().substring(0, q.correctAnswer.length > 20 ? 20 : q.correctAnswer.length));
            } else {
              isCorrect = userAnswer == q.correctAnswer;
            }

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 15),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('${index + 1}. ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Expanded(child: pw.Text(q.question, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 15),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.RichText(
                          text: pw.TextSpan(
                            children: [
                              const pw.TextSpan(text: 'Your Answer: '),
                              pw.TextSpan(
                                text: userAnswer,
                                style: pw.TextStyle(
                                  color: isCorrect ? PdfColors.green : PdfColors.red,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isCorrect) 
                          pw.Text('Correct Answer: ${q.correctAnswer}', style: const pw.TextStyle(color: PdfColors.green)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );

    // Save and Display/Download
    final bytes = await pdf.save();
    
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${chapterTitle}_Result.pdf',
    );
  }

  static pw.Widget _buildStat(String label, String value, {PdfColor color = PdfColors.black, pw.Font? font}) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
        pw.Text(value, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }
}
