import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctAnswerIndex;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.correctAnswerIndex,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
    question: json['question'] ?? '',
    options: List<String>.from(json['options'] ?? []),
    correctAnswerIndex: json['correctAnswerIndex'] ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'question': question,
    'options': options,
    'correctAnswerIndex': correctAnswerIndex,
  };
}

class Quiz {
  final String id;
  final String title;
  final List<QuizQuestion> questions;
  final DateTime createdAt;
  final bool public;
  final String? ownerId;

  Quiz({
    required this.id,
    required this.title,
    required this.questions,
    required this.createdAt,
    this.public = false,
    this.ownerId,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
    id: json['id'],
    title: json['title'] ?? '',
    questions: (json['questions'] as List? ?? [])
        .map((q) => QuizQuestion.fromJson(q))
        .toList(),
    createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    public: json['public'] ?? false,
    ownerId: json['userId'],
  );
}

class QuizService {
  static final changes = ValueNotifier<int>(0);

  static final List<Quiz> _localQuizzes = [
    Quiz(
      id: 'sample-1',
      title: 'Sample Computer Science Quiz',
      createdAt: DateTime.now(),
      questions: [
        QuizQuestion(
          question: 'What does HTTP stand for?',
          options: [
            'HyperText Transfer Protocol',
            'High Tech Transfer System',
            'Hyperlink Text Terminal Protocol',
            'Home Tool Transfer Program',
          ],
          correctAnswerIndex: 0,
        ),
        QuizQuestion(
          question: 'Which data structure follows First-In, First-Out (FIFO)?',
          options: ['Stack', 'Queue', 'Tree', 'Graph'],
          correctAnswerIndex: 1,
        ),
      ],
    ),
  ];

  static Future<List<Quiz>> getQuizzes() async {
    try {
      final res = await http
          .get(
            Uri.parse(
              '${AuthService.baseUrl}/quizzes/${AuthService.currentUserId}',
            ),
          )
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        return list.map((q) => Quiz.fromJson(q)).toList();
      }
    } catch (_) {}
    return List.unmodifiable(_localQuizzes);
  }

  static Future<void> saveQuiz(Quiz quiz) async {
    _localQuizzes.add(quiz);

    try {
      await http
          .post(
            Uri.parse('${AuthService.baseUrl}/quizzes'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': AuthService.currentUserId,
              'title': quiz.title,
              'questions': quiz.questions.map((q) => q.toJson()).toList(),
              'public': quiz.public,
            }),
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
    changes.value++;
  }

  static Future<void> updateQuiz(Quiz quiz) async {
    final res = await http.put(
      Uri.parse('${AuthService.baseUrl}/quiz/${quiz.id}'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'title': quiz.title,
        'questions': quiz.questions.map((q) => q.toJson()).toList(),
        'public': quiz.public,
      }),
    );
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
    changes.value++;
  }

  static Future<void> deleteQuiz(String id) async {
    final res = await http.delete(Uri.parse('${AuthService.baseUrl}/quiz/$id'));
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
    changes.value++;
  }

  static Future<Quiz> generateQuizFromSet(Map<String, dynamic> set) async {
    final String title = '${set['title'] ?? 'Study Set'} Quiz';
    final List<dynamic> rawCards = set['cards'] ?? [];
    final Random random = Random();

    final List<String> allAnswers = rawCards
        .map((c) => (c['answer'] as String? ?? '').trim())
        .where((a) => a.isNotEmpty)
        .toList();

    final List<QuizQuestion> questions = [];

    for (var i = 0; i < rawCards.length; i++) {
      final card = rawCards[i];
      final qText = (card['question'] as String? ?? '').trim();
      final correctAns = (card['answer'] as String? ?? '').trim();

      if (qText.isEmpty || correctAns.isEmpty) continue;

      final distractors = allAnswers.where((a) => a != correctAns).toList();
      distractors.shuffle(random);
      final chosenDistractors = distractors.take(3).toList();

      final fallbackDistractors = [
        'None of the above',
        'All of the above',
        'True',
        'False',
      ];
      for (final fallback in fallbackDistractors) {
        if (chosenDistractors.length >= 3) break;
        if (fallback != correctAns && !chosenDistractors.contains(fallback)) {
          chosenDistractors.add(fallback);
        }
      }

      final options = [correctAns, ...chosenDistractors];
      options.shuffle(random);
      final correctIndex = options.indexOf(correctAns);

      questions.add(
        QuizQuestion(
          question: qText,
          options: options,
          correctAnswerIndex: correctIndex,
        ),
      );
    }

    final newQuiz = Quiz(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      questions: questions,
      createdAt: DateTime.now(),
    );

    await saveQuiz(newQuiz);
    return newQuiz;
  }
}
