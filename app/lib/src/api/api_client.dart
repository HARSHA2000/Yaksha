import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../features/auth/auth_repository.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.body);
  final int statusCode;
  final String body;
  @override
  String toString() => 'ApiException($statusCode)';
}

/// Talks to the Go API. Every request carries the Firebase ID token.
class ApiClient {
  ApiClient({required this.baseUrl, required this.auth, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String baseUrl;
  final AuthRepository auth;
  final http.Client _http;

  Future<Map<String, dynamic>> getJson(String path) async {
    final token = await auth.idToken();
    final res = await _http
        .get(
          Uri.parse('$baseUrl$path'),
          headers: {
            'Accept': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(baseUrl: AppConfig.apiBaseUrl, auth: ref.watch(authRepositoryProvider)),
);

/// GET /v1/me: proves the whole chain (app -> Firebase token -> Go API verification).
final meProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.watch(apiClientProvider).getJson('/v1/me'),
);
