import 'dart:math';

import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../quiz_service.dart';
import 'quiz_editor_page.dart';

class QuizRunnerPage extends StatefulWidget {
  final Quiz quiz;

  const QuizRunnerPage({super.key, required this.quiz});

  @override
  State<QuizRunnerPage> createState() => _QuizRunnerPageState();
}

class _QuizRunnerPageState extends State<QuizRunnerPage> {
  late Quiz _quiz = widget.quiz;
  bool _saved = false;
  late List<QuizQuestion> _shuffledQuestions;
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedOptionIndex;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _prepareQuestions();
  }

  void _prepareQuestions() {
    final random = Random();
    _shuffledQuestions = _quiz.questions.map((q) {
      final originalCorrectText = q.options[q.correctAnswerIndex];
      final optionsCopy = List<String>.from(q.options)..shuffle(random);
      final newCorrectIndex = optionsCopy.indexOf(originalCorrectText);
      return QuizQuestion(
        question: q.question,
        options: optionsCopy,
        correctAnswerIndex: newCorrectIndex,
      );
    }).toList()..shuffle(random);
  }

  void _selectOption(int index) {
    if (_answered) return;
    setState(() {
      _selectedOptionIndex = index;
      _answered = true;
      if (index == _shuffledQuestions[_currentIndex].correctAnswerIndex) {
        _score++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _shuffledQuestions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = null;
        _answered = false;
      });
    } else {
      _showResultsDialog();
    }
  }

  void _showResultsDialog() {
    final total = _shuffledQuestions.length;
    final percentage = total > 0 ? ((_score / total) * 100).round() : 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Quiz Complete! 🎉', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Score: $_score / $total ($percentage%)',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                percentage >= 80
                    ? 'Outstanding job! Keep up the great work!'
                    : percentage >= 50
                    ? 'Good effort! Review your cards and try again.'
                    : 'Don\'t give up! Study the set and retry.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _prepareQuestions();
                  _currentIndex = 0;
                  _score = 0;
                  _selectedOptionIndex = null;
                  _answered = false;
                });
              },
              child: const Text('Retake'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<Quiz>(
      context,
      MaterialPageRoute(builder: (context) => QuizEditorPage(quiz: _quiz)),
    );
    if (updated == null) return;
    setState(() {
      _quiz = updated;
      _prepareQuestions();
      _currentIndex = 0;
      _score = 0;
      _selectedOptionIndex = null;
      _answered = false;
    });
  }

  Future<void> _saveCopy() async {
    await QuizService.saveQuiz(
      Quiz(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _quiz.title,
        questions: _quiz.questions,
        createdAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved to your library')));
  }

  @override
  Widget build(BuildContext context) {
    final editButton = AuthService.owns(_quiz.ownerId)
        ? IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit quiz',
            onPressed: _edit,
          )
        : IconButton(
            icon: Icon(
              _saved ? Icons.bookmark_added : Icons.bookmark_add_outlined,
            ),
            tooltip: _saved ? 'Saved' : 'Save to your library',
            onPressed: _saved ? null : _saveCopy,
          );

    if (_shuffledQuestions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(_quiz.title), actions: [editButton]),
        body: const Center(child: Text('This quiz has no questions.')),
      );
    }

    final currentQuestion = _shuffledQuestions[_currentIndex];
    final total = _shuffledQuestions.length;

    return Scaffold(
      appBar: AppBar(title: Text(_quiz.title), actions: [editButton]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: (_currentIndex + 1) / total,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${_currentIndex + 1} of $total',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Score: $_score',
                  style: const TextStyle(
                    color: Colors.deepPurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  currentQuestion.question,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: currentQuestion.options.length,
                itemBuilder: (context, index) {
                  final optionText = currentQuestion.options[index];
                  final isCorrect = index == currentQuestion.correctAnswerIndex;
                  final isSelected = index == _selectedOptionIndex;

                  Color btnColor = Colors.white;
                  Color borderColor = Colors.grey.shade400;

                  if (_answered) {
                    if (isCorrect) {
                      btnColor = Colors.green.shade100;
                      borderColor = Colors.green;
                    } else if (isSelected) {
                      btnColor = Colors.red.shade100;
                      borderColor = Colors.red;
                    }
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: btnColor,
                        side: BorderSide(
                          color: borderColor,
                          width: _answered && (isCorrect || isSelected) ? 2 : 1,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () => _selectOption(index),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              optionText,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          if (_answered && isCorrect)
                            const Icon(Icons.check_circle, color: Colors.green),
                          if (_answered && isSelected && !isCorrect)
                            const Icon(Icons.cancel, color: Colors.red),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_answered)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _nextQuestion,
                child: Text(
                  _currentIndex < total - 1 ? 'Next Question' : 'View Results',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
