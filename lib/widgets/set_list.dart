import 'package:flutter/material.dart';

import '../note_service.dart';
import '../quiz_service.dart';
import '../screens/note_editor.dart';
import '../screens/quiz_runner_page.dart';
import '../screens/set_viewer.dart';
import '../set_service.dart';
import '../study_item.dart';
import 'swipe_to_delete.dart';

class SetList extends StatelessWidget {
  final Future<List<StudyItem>> items;

  final int? limit;

  final String? emptyText;

  const SetList({super.key, required this.items, this.limit, this.emptyText});

  static const _typeNames = {
    StudyItemType.set: 'flashcard set',
    StudyItemType.note: 'note',
    StudyItemType.quiz: 'quiz',
  };

  static const icons = {
    StudyItemType.set: Icons.style,
    StudyItemType.note: Icons.note_alt,
    StudyItemType.quiz: Icons.quiz,
  };
  static const colors = {
    StudyItemType.set: Colors.orange,
    StudyItemType.note: Colors.blue,
    StudyItemType.quiz: Colors.green,
  };

  Future<void> _delete(StudyItem item) async {
    switch (item.type) {
      case StudyItemType.set:
        await SetService.deleteSet(item.id);
      case StudyItemType.note:
        await NoteService.deleteNote(item.id);
      case StudyItemType.quiz:
        await QuizService.deleteQuiz(item.id);
    }
  }

  static void open(BuildContext context, StudyItem item) {
    final Widget page = switch (item.type) {
      StudyItemType.set => SetViewerPage(setId: item.id, title: item.title),
      StudyItemType.note => NoteEditorPage(note: item.source as Note),
      StudyItemType.quiz => QuizRunnerPage(quiz: item.source as Quiz),
    };
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  String _subtitle(StudyItem item) {
    switch (item.type) {
      case StudyItemType.set:
        return 'Flashcards';
      case StudyItemType.note:
        return 'Note';
      case StudyItemType.quiz:
        final count = (item.source as Quiz).questions.length;
        return 'Quiz · $count question${count == 1 ? '' : 's'}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<StudyItem>>(
      future: items,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text('Could not load your study material');
        }

        var data = snapshot.data!;
        if (limit != null) data = data.take(limit!).toList();
        if (data.isEmpty) {
          return Text(emptyText ?? 'No sets, notes or quizzes yet');
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: data.length,
          itemBuilder: (context, index) {
            final item = data[index];
            final color = colors[item.type]!;

            return SwipeToDelete(
              itemKey: ValueKey('${item.type.name}-${item.id}'),
              kind: _typeNames[item.type]!,
              title: item.title,
              onDelete: () => _delete(item),
              child: Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.shade100,
                    child: Icon(icons[item.type], color: color.shade800),
                  ),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(_subtitle(item)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.isPublic case final isPublic?)
                        Icon(
                          isPublic ? Icons.public : Icons.lock,
                          size: 18,
                          color: Colors.grey,
                        ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => open(context, item),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
