import 'package:flutter/material.dart';

import '../quiz_service.dart';
import '../set_service.dart';
import 'quiz_runner_page.dart';

class QuizEditorPage extends StatefulWidget {
  const QuizEditorPage({super.key});

  @override
  State<QuizEditorPage> createState() => _QuizEditorPageState();
}

class _QuizEditorPageState extends State<QuizEditorPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<dynamic>> _setsFuture;

  // Manual creation state
  final _titleController = TextEditingController();
  final List<_ManualQuestion> _questions = [_ManualQuestion()];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _setsFuture = SetService.getSets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    for (final q in _questions) {
      q.dispose();
    }
    super.dispose();
  }

  void _addManualQuestion() {
    setState(() {
      _questions.add(_ManualQuestion());
    });
  }

  void _removeManualQuestion(int index) {
    if (_questions.length > 1) {
      setState(() {
        final q = _questions.removeAt(index);
        q.dispose();
      });
    }
  }

  void _saveManualQuiz() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a quiz title')),
      );
      return;
    }

    final quizQuestions = <QuizQuestion>[];
    for (final q in _questions) {
      final text = q.question.text.trim();
      final correctAns = q.opt1.text.trim();
      final opt2 = q.opt2.text.trim();
      final opt3 = q.opt3.text.trim();
      final opt4 = q.opt4.text.trim();

      if (text.isNotEmpty && correctAns.isNotEmpty && opt2.isNotEmpty) {
        final options = [correctAns, opt2];
        if (opt3.isNotEmpty) options.add(opt3);
        if (opt4.isNotEmpty) options.add(opt4);

        // Randomize option order so the correct answer isn't always choice A
        options.shuffle();
        final correctIndex = options.indexOf(correctAns);

        quizQuestions.add(
          QuizQuestion(
            question: text,
            options: options,
            correctAnswerIndex: correctIndex,
          ),
        );
      }
    }

    if (quizQuestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one valid question with options')),
      );
      return;
    }

    final quiz = Quiz(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      questions: quizQuestions,
      createdAt: DateTime.now(),
    );

    QuizService.saveQuiz(quiz);
    Navigator.pop(context, true);
  }

  void _generateFromDeck(Map<String, dynamic> setSummary) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final fullSet = await SetService.getSet(setSummary['id']);
      if (!mounted) return;
      Navigator.pop(context); // close loading

      final cards = (fullSet['cards'] as List<dynamic>? ?? []);
      if (cards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selected study set has no cards to generate a quiz from.')),
        );
        return;
      }

      final quiz = QuizService.generateQuizFromSet(fullSet);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizRunnerPage(quiz: quiz),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.pop(context); // close loading
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load study set.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Quiz'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.auto_awesome), text: 'From Flashcards'),
            Tab(icon: Icon(Icons.edit_note), text: 'Manual Creation'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Generate from Flashcard Set
          FutureBuilder<List<dynamic>>(
            future: _setsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final sets = snapshot.data ?? [];
              if (sets.isEmpty) {
                return const Center(
                  child: Text('No study sets found. Create a flashcard deck first!'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: sets.length,
                itemBuilder: (context, index) {
                  final set = sets[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.style)),
                      title: Text(
                        set['title'] ?? 'Untitled Set',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('Tap to auto-generate a quiz'),
                      trailing: const Icon(Icons.play_arrow),
                      onTap: () => _generateFromDeck(set),
                    ),
                  );
                },
              );
            },
          ),

          // Tab 2: Manual Quiz Creator
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Quiz Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < _questions.length; i++)
                Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Question ${i + 1}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            if (_questions.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _removeManualQuestion(i),
                              ),
                          ],
                        ),
                        TextField(
                          controller: _questions[i].question,
                          decoration: const InputDecoration(labelText: 'Question Prompt'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _questions[i].opt1,
                          decoration: const InputDecoration(labelText: 'Option 1 (Correct Answer)'),
                        ),
                        TextField(
                          controller: _questions[i].opt2,
                          decoration: const InputDecoration(labelText: 'Option 2'),
                        ),
                        TextField(
                          controller: _questions[i].opt3,
                          decoration: const InputDecoration(labelText: 'Option 3 (Optional)'),
                        ),
                        TextField(
                          controller: _questions[i].opt4,
                          decoration: const InputDecoration(labelText: 'Option 4 (Optional)'),
                        ),
                      ],
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _addManualQuestion,
                icon: const Icon(Icons.add),
                label: const Text('Add Question'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _saveManualQuiz,
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(14)),
                child: const Text('Save Quiz'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ManualQuestion {
  final question = TextEditingController();
  final opt1 = TextEditingController();
  final opt2 = TextEditingController();
  final opt3 = TextEditingController();
  final opt4 = TextEditingController();
  int correctIndex = 0;

  void dispose() {
    question.dispose();
    opt1.dispose();
    opt2.dispose();
    opt3.dispose();
    opt4.dispose();
  }
}
