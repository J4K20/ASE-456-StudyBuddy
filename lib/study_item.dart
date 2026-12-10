import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

import 'note_service.dart';
import 'quiz_service.dart';
import 'set_service.dart';

enum StudyItemType { set, note, quiz }

class StudyItem {
  final StudyItemType type;
  final String id;
  final String title;
  final DateTime date;

  final Object source;
  final String? ownerId;
  final String? ownerName;

  StudyItem({
    required this.type,
    required this.id,
    required this.title,
    required this.date,
    required this.source,
    this.ownerId,
    this.ownerName,
  });

  bool get isMine => AuthService.owns(ownerId);

  bool? get isPublic => switch (type) {
    StudyItemType.set => (source as Map)['public'] == true,
    StudyItemType.quiz => (source as Quiz).public,
    StudyItemType.note => null,
  };
}

class StudyLibrary {
  static final changes = Listenable.merge([
    SetService.changes,
    NoteService.changes,
    QuizService.changes,
  ]);

  static Future<List<StudyItem>> load() async {
    final sets = await SetService.getSets();
    final notes = await NoteService.getNotes();
    final quizzes = await QuizService.getQuizzes();
    final items = [
      for (final s in sets)
        StudyItem(
          type: StudyItemType.set,
          id: s['id'],
          title: s['title'],
          date: _setDate(s),
          source: s,
        ),
      for (final n in notes)
        StudyItem(
          type: StudyItemType.note,
          id: n.id,
          title: n.title,
          date: n.updatedAt,
          source: n,
        ),
      for (final q in quizzes)
        StudyItem(
          type: StudyItemType.quiz,
          id: q.id,
          title: q.title,
          date: q.createdAt,
          source: q,
        ),
    ];
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  static Future<List<StudyItem>> search(
    String query, {
    StudyItemType? type,
  }) async {
    final res = await http
        .get(
          Uri.parse('${AuthService.baseUrl}/search').replace(
            queryParameters: {
              'q': query,
              'userId': AuthService.currentUserId ?? '',
              'type': type?.name ?? 'all',
            },
          ),
        )
        .timeout(const Duration(seconds: 2));
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }

    final list = jsonDecode(res.body) as List;
    return [
      for (final r in list)
        if (r['type'] == 'quiz')
          StudyItem(
            type: StudyItemType.quiz,
            id: r['id'],
            title: r['title'],
            date: DateTime.tryParse(r['createdAt'] ?? '') ?? DateTime.now(),
            source: Quiz.fromJson(r),
            ownerId: r['userId'],
            ownerName: r['ownerName'],
          )
        else
          StudyItem(
            type: StudyItemType.set,
            id: r['id'],
            title: r['title'],
            date: _setDate(r),
            source: r,
            ownerId: r['userId'],
            ownerName: r['ownerName'],
          ),
    ];
  }

  static DateTime _setDate(dynamic set) {
    final created = DateTime.tryParse(set['createdAt'] ?? '');
    if (created != null) return created;
    final millis = int.tryParse(set['id']);
    if (millis != null) return DateTime.fromMillisecondsSinceEpoch(millis);
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
