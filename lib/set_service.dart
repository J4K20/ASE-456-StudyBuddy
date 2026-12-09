import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

class SetService {
  // Bumped after a set is created or deleted so every set list can reload.
  static final changes = ValueNotifier<int>(0);

  static Future<List<dynamic>> getSets() async {
    final res = await http.get(
      Uri.parse('${AuthService.baseUrl}/sets/${AuthService.currentUserId}'),
    );
    return jsonDecode(res.body);
  }

  static Future<String> createSet(
    String title,
    bool public, [
    List<Map<String, String>> cards = const [],
  ]) async {
    final res = await http.post(
      Uri.parse('${AuthService.baseUrl}/sets'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'userId': AuthService.currentUserId,
        'title': title,
        'public': public,
        'cards': cards,
      }),
    );
    changes.value++;
    return jsonDecode(res.body)['id'];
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
    final res = await http.get(Uri.parse('${AuthService.baseUrl}/set/$id'));
    return jsonDecode(res.body);
  }
}
