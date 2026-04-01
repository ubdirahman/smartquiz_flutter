import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/supabase_service.dart';
import '../services/localstore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../models/chapter.dart';
import '../widgets/gradient_button.dart';
import '../main.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as pdf_parser;
import 'package:archive/archive.dart';
import 'package:xml/xml.dart' as xml;

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final LocalstoreService _localstoreService = LocalstoreService();
  final _titleController = TextEditingController();
  
  PlatformFile? _selectedFile;
  bool _isProcessing = false;
  List<Chapter> _recentChapters = [];
  bool _isLoadingChapters = true;

  @override
  void initState() {
    super.initState();
    _loadChapters();
  }

  Future<void> _loadChapters() async {
    try {
      final user = _supabaseService.currentUser;
      if (user == null || user.id == 'guest-user') {
        if (mounted) setState(() => _isLoadingChapters = false);
        return;
      }
      
      final chapters = await _localstoreService.getRecentChapters(user.id);
      if (mounted) {
        setState(() {
          _recentChapters = chapters;
          _isLoadingChapters = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingChapters = false);
    }
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'png', 'jpg', 'jpeg', 'pptx', 'ppt'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFile = result.files.first;
          // Auto-fill title if empty
          if (_titleController.text.trim().isEmpty) {
            final fileName = _selectedFile!.name;
            _titleController.text = fileName.split('.').first;
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error selecting file')),
      );
    }
  }

  Future<String> _extractText(PlatformFile file) async {
    if (file.bytes == null) return "";
    
    final extension = file.extension?.toLowerCase();
    
    if (extension == 'pdf') {
      try {
        final pdf_parser.PdfDocument document = pdf_parser.PdfDocument(inputBytes: file.bytes);
        final pdf_parser.PdfTextExtractor extractor = pdf_parser.PdfTextExtractor(document);
        String text = extractor.extractText();
        document.dispose();
        
        if (text.trim().isEmpty) {
          return "Extracted content from ${file.name} (No text found, possibly scans)";
        }
        return text;
      } catch (e) {
        debugPrint('Error extracting PDF text: $e');
      }
    }

    if (extension == 'pptx') {
      try {
        final archive = ZipDecoder().decodeBytes(file.bytes!);
        final List<String> slideTexts = [];
        
        // pptx slides are in ppt/slides/slide[n].xml
        final slideFiles = archive.where((f) => f.name.startsWith('ppt/slides/slide') && f.name.endsWith('.xml')).toList();
        
        // Sort by name to keep slides in order
        slideFiles.sort((a, b) => a.name.compareTo(b.name));

        for (final slideFile in slideFiles) {
          final content = utf8.decode(slideFile.content as List<int>);
          final document = xml.XmlDocument.parse(content);
          // Find all <a:t> tags which contain text
          final textNodes = document.findAllElements('a:t');
          final slideText = textNodes.map((node) => node.innerText).join(' ');
          if (slideText.trim().isNotEmpty) {
            slideTexts.add(slideText);
          }
        }
        
        return slideTexts.join('\n\n');
      } catch (e) {
        debugPrint('Error extracting PPTX text: $e');
      }
    }

    try {
      if (file.bytes != null) {
        try {
          return utf8.decode(file.bytes!);
        } catch (_) {
          return String.fromCharCodes(file.bytes!);
        }
      }
      return "Extracted content from ${file.name}";
    } catch (e) {
      return "Extracted content from ${file.name}";
    }
  }

  Future<int?> _getPageCount(PlatformFile file) async {
    if (file.bytes == null) return null;
    
    final extension = file.extension?.toLowerCase();
    
    if (extension == 'pdf') {
      try {
        final pdf_parser.PdfDocument document = pdf_parser.PdfDocument(inputBytes: file.bytes);
        final int pageCount = document.pages.count;
        document.dispose();
        return pageCount;
      } catch (e) {
        debugPrint('Error counting PDF pages: $e');
        return null;
      }
    }

    if (extension == 'pptx') {
      try {
        final archive = ZipDecoder().decodeBytes(file.bytes!);
        final slideFiles = archive.where((f) => f.name.startsWith('ppt/slides/slide') && f.name.endsWith('.xml')).toList();
        return slideFiles.length > 0 ? slideFiles.length : 1;
      } catch (e) {
        debugPrint('Error counting PPTX slides: $e');
        return 1;
      }
    }
    
    // For other formats (Word, PPT, Text), we estimate based on text length.
    try {
      final text = await _extractText(file);
      final wordCount = text.split(RegExp(r'\s+')).length;
      final estimate = (wordCount / 400).ceil(); // ~400 words per page
      return estimate > 0 ? estimate : 1;
    } catch (_) {
      return 1;
    }
  }

  Future<void> _handleUpload() async {
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a file')),
      );
      return;
    }
    
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title')),
      );
      return;
    }

    if (_selectedFile!.bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read file data. Please try again.')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final user = _supabaseService.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in first')),
        );
        return;
      }

      final contentText = await _extractText(_selectedFile!);
      
      // 1. Save chapter locally (skip supabase storage)
      final chapter = await _localstoreService.saveChapter(user.id, title, contentText);
      
      final pageCount = await _getPageCount(_selectedFile!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI is generating ${pageCount ?? ""} questions...')),
        );
      }

      // 2. Generate questions from Supabase AI Edge Function
      final questions = await _supabaseService.generateQuiz(
        title, 
        contentText, 
        questionCount: pageCount,
      );
      
      // 3. Save questions locally
      await _localstoreService.saveQuestions(chapter.id, questions);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quiz generated successfully!')),
        );
        _loadChapters(); // refresh list
        
        setState(() {
          _selectedFile = null;
          _titleController.clear();
        });

        // Navigate to quiz tab
        MainScreen.switchTab(1, chapterId: chapter.id, title: title);
        
        _loadChapters(); // Refresh again 
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.destructive),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header (Logo and Text)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/logo.png',
                    height: 48, // Adjusted size
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 12),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Inter', // Ensuring it uses the app font
                      ),
                      children: [
                        TextSpan(
                          text: 'Ardey ',
                          style: TextStyle(color: AppTheme.primary), // Blue
                        ),
                        TextSpan(
                          text: 'Caawiye',
                          style: TextStyle(color: AppTheme.success), // Green
                        ),
                      ],
                    ),
                  ),
                ],
              ).animate().slideX(begin: -0.2).fadeIn(),
              
              const SizedBox(height: 16),
              
              // Upload Card
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.upload_file, color: AppTheme.primary, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Upload Chapter',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.foreground,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        hintText: 'Chapter title',
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: _pickFile,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _selectedFile != null ? AppTheme.primary : AppTheme.border,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          color: _selectedFile != null ? AppTheme.primary.withOpacity(0.05) : null,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 40,
                              color: _selectedFile != null ? AppTheme.primary : AppTheme.mutedForeground,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedFile != null ? _selectedFile!.name : 'Tap to select PDF, PPTX, Text, or Image',
                              style: TextStyle(
                                color: _selectedFile != null ? AppTheme.primary : AppTheme.foreground,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GradientButton(
                      text: _isProcessing ? 'AI is processing...' : 'Generate Quiz',
                      icon: _isProcessing ? null : const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                      gradient: AppTheme.primaryGradient,
                      isLoading: _isProcessing,
                      onPressed: _selectedFile == null ? null : _handleUpload,
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms),
              
              const SizedBox(height: 32),
              
              // Recent Chapters
              const Text(
                'RECENT CHAPTERS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.mutedForeground,
                  letterSpacing: 1.2,
                ),
              ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 12),
              
              if (_isLoadingChapters)
                const Center(child: CircularProgressIndicator())
              else if (_recentChapters.isEmpty)
                const Text('No chapters yet.', style: TextStyle(color: AppTheme.mutedForeground))
              else
                ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: _recentChapters.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final chapter = _recentChapters[index];
                    return GlassCard(
                      padding: const EdgeInsets.all(12),
                      onTap: () {
                        MainScreen.switchTab(1, chapterId: chapter.id, title: chapter.title);
                      },
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.book, color: AppTheme.primary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  chapter.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.foreground,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${chapter.createdAt.day}/${chapter.createdAt.month}/${chapter.createdAt.year}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppTheme.mutedForeground),
                        ],
                      ),
                    ).animate().fadeIn(delay: Duration(milliseconds: 500 + (index * 100)));
                  },
                ),
                
              const SizedBox(height: 80), // Space for bottom nav
            ],
          ),
        ),
      ),
    );
  }
}
