import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

class SetService {
  // Bumped after a set is created, updated or deleted so every set list can
  // reload.
  static final changes = ValueNotifier<int>(0);

  static final List<Map<String, dynamic>> _localSets = [
    {
      'id': 'local-set-1',
      'title': 'Computer Science Flashcards',
      'public': true,
      'cards': [
        {'question': 'What is CPU?', 'answer': 'Central Processing Unit'},
        {'question': 'What is RAM?', 'answer': 'Random Access Memory'},
        {
          'question': 'What does HTTP stand for?',
          'answer': 'HyperText Transfer Protocol',
        },
      ],
    },
  ];

  static Future<List<dynamic>> getSets() async {
    try {
      final res = await http
          .get(
            Uri.parse(
              '${AuthService.baseUrl}/sets/${AuthService.currentUserId}',
            ),
          )
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (_) {}
    return _localSets;
  }

  static Future<String> createSet(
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
      final res = await http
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
      if (res.statusCode == 201) {
        newSet['id'] = jsonDecode(res.body)['id'];
      }
    } catch (_) {}
    changes.value++;
    return newSet['id'] as String;
  }

  static Future<List<Map<String, String>>> convertPdf(
    String filename,
    List<int> bytes,
    int cardCount,
  ) async {
    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/convert'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'filename': filename,
        'pdf': base64Encode(bytes),
        'cardCount': cardCount,
      }),
    );
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
    final cards = jsonDecode(res.body)['cards'] as List;
    return cards.map((c) => Map<String, String>.from(c)).toList();
  }

  static Future<void> updateSet(
    String id,
    String title,
    bool public,
    List<Map<String, String>> cards,
  ) async {
    final res = await http.put(
      Uri.parse('${AuthService.baseUrl}/set/$id'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'title': title, 'public': public, 'cards': cards}),
    );
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
    changes.value++;
  }

  static Future<void> deleteSet(String id) async {
    final res = await http.delete(Uri.parse('${AuthService.baseUrl}/set/$id'));
    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }
    changes.value++;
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
