import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class SetService {
  static final List<Map<String, dynamic>> _localSets = [
    {
      'id': 'local-set-1',
      'title': 'Computer Science Flashcards',
      'public': true,
      'cards': [
        {'question': 'What is CPU?', 'answer': 'Central Processing Unit'},
        {'question': 'What is RAM?', 'answer': 'Random Access Memory'},
        {'question': 'What does HTTP stand for?', 'answer': 'HyperText Transfer Protocol'},
      ],
    },
  ];

  static Future<List<dynamic>> getSets() async {
    try {
      final res = await http
          .get(
            Uri.parse('${AuthService.baseUrl}/sets/${AuthService.currentUserId}'),
          )
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (_) {}
    return _localSets;
  }

  static Future<void> createSet(
    String title,
    bool public, [
    List<Map<String, String>> cards = const [],
  ]) async {
    final newSet = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': title,
      'public': public,
      'cards': cards,
    };
    _localSets.add(newSet);

    try {
      await http
          .post(
            Uri.parse('${AuthService.baseUrl}/sets'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'userId': AuthService.currentUserId,
              'title': title,
              'public': public,
              'cards': cards,
            }),
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> getSet(String id) async {
    try {
      final res = await http
          .get(Uri.parse('${AuthService.baseUrl}/set/$id'))
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (_) {}
    return _localSets.firstWhere(
      (s) => s['id'] == id,
      orElse: () => {
        'id': id,
        'title': 'Study Set',
        'public': false,
        'cards': [],
      },
    );
  }
}
