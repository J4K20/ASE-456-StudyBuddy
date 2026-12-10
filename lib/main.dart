import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'screens/auth_page.dart';
import 'screens/note_editor.dart';
import 'screens/notes_list_page.dart';
import 'screens/quiz_editor_page.dart';
import 'screens/quiz_list_page.dart';
import 'screens/set_page.dart';
import 'study_item.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Buddy',
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: child,
          ),
        ),
      ),
      home: const AuthPage(),
      routes: {
        '/notes': (context) => const NotesListPage(),
        '/notes/create': (context) => const NoteEditorPage(),
        '/quizzes': (context) => const QuizListPage(),
        '/quizzes/create': (context) => const QuizEditorPage(),
        '/flashcards': (context) => const SetPage(type: StudyItemType.set),
      },
    );
  }
}
