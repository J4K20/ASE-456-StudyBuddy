import 'dart:math';

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctAnswerIndex;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.correctAnswerIndex,
  });
}

class Quiz {
  final String id;
  final String title;
  final List<QuizQuestion> questions;
  final DateTime createdAt;

  Quiz({
    required this.id,
    required this.title,
    required this.questions,
    required this.createdAt,
  });
}

class QuizService {
  static final List<Quiz> _quizzes = [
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

  static List<Quiz> getQuizzes() => List.unmodifiable(_quizzes);

  static void saveQuiz(Quiz quiz) {
    _quizzes.removeWhere((q) => q.id == quiz.id);
    _quizzes.add(quiz);
  }

  static void deleteQuiz(String id) {
    _quizzes.removeWhere((q) => q.id == id);
  }

  /// Automatically generates multiple-choice quiz questions from a flashcard set.
  static Quiz generateQuizFromSet(Map<String, dynamic> set) {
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

      // Pick up to 3 distractor answers from other cards
      final distractors = allAnswers.where((a) => a != correctAns).toList();
      distractors.shuffle(random);
      final chosenDistractors = distractors.take(3).toList();

      // If not enough distractors from deck, add general fallback choices
      final fallbackDistractors = ['None of the above', 'All of the above', 'True', 'False'];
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

    saveQuiz(newQuiz);
    return newQuiz;
  }
}
