import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({
    http.Client? client,
    this.baseUrl = 'https://choco-delight-backend.vercel.app/api',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Future<dynamic> getJson(String path, {String? token}) async {
    final response = await _client.get(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map<String, dynamic> && body['error'] is String
          ? body['error'] as String
          : 'Request failed: ${response.statusCode}';
      throw ApiException(message, response.statusCode);
    }
    return body;
  }

  Future<dynamic> postJson(
    String path,
    Map<String, dynamic> payload, {
    String? token,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map<String, dynamic> && body['error'] is String
          ? body['error'] as String
          : 'Request failed: ${response.statusCode}';
      throw ApiException(message, response.statusCode);
    }
    return body;
  }

  Future<dynamic> putJson(
    String path,
    Map<String, dynamic> payload, {
    String? token,
  }) async {
    final response = await _client.put(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map<String, dynamic> && body['error'] is String
          ? body['error'] as String
          : 'Request failed: ${response.statusCode}';
      throw ApiException(message, response.statusCode);
    }
    return body;
  }

  Future<dynamic> patchJson(
    String path,
    Map<String, dynamic> payload, {
    String? token,
  }) async {
    final response = await _client.patch(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map<String, dynamic> && body['error'] is String
          ? body['error'] as String
          : 'Request failed: ${response.statusCode}';
      throw ApiException(message, response.statusCode);
    }
    return body;
  }

  Future<void> deleteJson(String path, {String? token}) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = response.body.isEmpty ? null : jsonDecode(response.body);
      final message = body is Map<String, dynamic> && body['error'] is String
          ? body['error'] as String
          : 'Request failed: ${response.statusCode}';
      throw ApiException(message, response.statusCode);
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.message, this.statusCode);
  final String message;
  final int statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
