class Note {
  final String id;
  final String title;
  final String content;
  final DateTime updatedAt;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAt,
  });
}

class NoteService {
  static final List<Note> _notes = [
    Note(
      id: '1',
      title: 'StudyBuddy Architecture Notes',
      content: '''# StudyBuddy Notes

Welcome to live **Markdown** taking in *StudyBuddy*!

## Core Features
- Live Markdown styling
- Auto list formatting
- Code blocks & Links

```dart
import 'package:markdown_editor_live/markdown_editor_live.dart';
```
''',
      updatedAt: DateTime.now(),
    ),
  ];

  static List<Note> getNotes() => List.unmodifiable(_notes);

  static void saveNote(String title, String content, {String? id}) {
    if (id != null) {
      final index = _notes.indexWhere((n) => n.id == id);
      if (index != -1) {
        _notes[index] = Note(
          id: id,
          title: title,
          content: content,
          updatedAt: DateTime.now(),
        );
        return;
      }
    }
    _notes.add(
      Note(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        content: content,
        updatedAt: DateTime.now(),
      ),
    );
  }

  static void deleteNote(String id) {
    _notes.removeWhere((n) => n.id == id);
  }
}
