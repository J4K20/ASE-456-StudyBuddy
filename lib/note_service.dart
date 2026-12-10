import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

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

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'],
    title: json['title'] ?? '',
    content: json['content'] ?? '',
    updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
  );
}

class NoteService {
  static final changes = ValueNotifier<int>(0);

  static final List<Note> _localNotes = [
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

  static Future<List<Note>> getNotes() async {
    try {
      final res = await http
          .get(
            Uri.parse(
              '${AuthService.baseUrl}/notes/${AuthService.currentUserId}',
            ),
          )
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        return list.map((n) => Note.fromJson(n)).toList();
      }
    } catch (_) {}
    return List.unmodifiable(_localNotes);
  }

  static Future<void> saveNote(
    String title,
    String content, {
    String? id,
  }) async {
    if (id == null) {
      await _createNote(title, content);
    } else {
      await _updateNote(id, title, content);
    }
    changes.value++;
  }

  static Future<void> _createNote(String title, String content) async {
    _localNotes.add(
      Note(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        content: content,
        updatedAt: DateTime.now(),
      ),
    );

    try {
      await http
          .post(
            Uri.parse('${AuthService.baseUrl}/notes'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': AuthService.currentUserId,
              'title': title,
              'content': content,
            }),
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  static Future<void> _updateNote(
    String id,
    String title,
    String content,
  ) async {
    final res = await http.put(
      Uri.parse('${AuthService.baseUrl}/note/$id'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'title': title, 'content': content}),
    );
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
  }

  static Future<void> deleteNote(String id) async {
    final res = await http.delete(Uri.parse('${AuthService.baseUrl}/note/$id'));
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
    changes.value++;
  }
}
