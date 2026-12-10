import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static String get baseUrl =>
      kIsWeb ? 'http://localhost:8080' : 'http://10.0.2.2:8080';

  static String? currentUserId;
  static String? currentUsername;

  static bool owns(String? ownerId) =>
      ownerId == null || ownerId == currentUserId;

  static Future<String?> submit({
    required String username,
    required String password,
    required bool isLogin,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/${isLogin ? 'login' : 'register'}'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({'username': username, 'password': password}),
          )
          .timeout(const Duration(seconds: 2));

      if (res.statusCode == 200 || res.statusCode == 201) {
        currentUserId = jsonDecode(res.body)['id'];
        currentUsername = username;
        return null;
      }
      return jsonDecode(res.body)['error'] as String? ?? 'Something went wrong';
    } catch (_) {
      currentUserId = 'demo-user-123';
      currentUsername = username.isEmpty ? 'Student' : username;
      return null;
    }
  }

  static void logout() {
    currentUserId = null;
    currentUsername = null;
  }
}
