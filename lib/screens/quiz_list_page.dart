import 'package:flutter/material.dart';

import '../quiz_service.dart';
import '../widgets/swipe_to_delete.dart';
import 'quiz_editor_page.dart';
import 'quiz_runner_page.dart';

class QuizListPage extends StatefulWidget {
  const QuizListPage({super.key});

  @override
  State<QuizListPage> createState() => _QuizListPageState();
}

class _QuizListPageState extends State<QuizListPage> {
  late Future<List<Quiz>> _quizzes;

  @override
  void initState() {
    super.initState();
    _quizzes = QuizService.getQuizzes();
    QuizService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    QuizService.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    setState(() {
      _quizzes = QuizService.getQuizzes();
    });
  }

  void _openQuizRunner(Quiz quiz) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => QuizRunnerPage(quiz: quiz)),
    );
    _reload();
  }

  void _openQuizCreator() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const QuizEditorPage()),
    );
    if (result == true) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Interactive Quizzes')),
      body: FutureBuilder<List<Quiz>>(
        future: _quizzes,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final quizzes = snapshot.data ?? [];
          return quizzes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.quiz_outlined,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      const Text('No quizzes available yet'),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _openQuizCreator,
                        icon: const Icon(Icons.add),
                        label: const Text('Create or Generate Quiz'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: quizzes.length,
                  itemBuilder: (context, index) {
                    final quiz = quizzes[index];
                    return SwipeToDelete(
                      itemKey: ValueKey(quiz.id),
                      kind: 'quiz',
                      title: quiz.title,
                      onDelete: () => QuizService.deleteQuiz(quiz.id),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.green.shade100,
                            child: const Icon(Icons.quiz, color: Colors.green),
                          ),
                          title: Text(
                            quiz.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('${quiz.questions.length} Questions'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                quiz.public ? Icons.public : Icons.lock,
                                size: 18,
                                color: Colors.grey,
                              ),
                              const Icon(Icons.play_arrow),
                            ],
                          ),
                          onTap: () => _openQuizRunner(quiz),
                        ),
                      ),
                    );
                  },
                );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openQuizCreator,
        icon: const Icon(Icons.add),
        label: const Text('New Quiz'),
      ),
    );
  }
}
