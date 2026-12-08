import '../../../core/network/api_client.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    role: json['role'] as String? ?? 'CUSTOMER',
  );

  final String id;
  final String name;
  final String email;
  final String role;
}

class AuthResult {
  const AuthResult({required this.user, required this.token});

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
    user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    token: json['token'] as String? ?? '',
  );

  final AuthUser user;
  final String token;
}

class AuthService {
  AuthService({ApiClient? client, FlutterSecureStorage? storage})
    : _client = client ?? ApiClient(),
      _storage = storage ?? const FlutterSecureStorage();

  final ApiClient _client;
  final FlutterSecureStorage _storage;

  static const tokenKey = 'choco_auth_token';
  static const idKey = 'choco_auth_user_id';
  static const nameKey = 'choco_auth_user_name';
  static const emailKey = 'choco_auth_user_email';
  static const roleKey = 'choco_auth_user_role';

  Future<AuthResult> login(String email, String password) async {
    final json = await _client.postJson('/auth/login', {
      'email': email,
      'password': password,
    });
    final result = AuthResult.fromJson(json as Map<String, dynamic>);
    await saveSession(result);
    return result;
  }

  Future<AuthResult> register(
    String name,
    String email,
    String password,
  ) async {
    final json = await _client.postJson('/auth/register', {
      'name': name,
      'email': email,
      'password': password,
    });
    final result = AuthResult.fromJson(json as Map<String, dynamic>);
    await saveSession(result);
    return result;
  }

  Future<void> saveSession(AuthResult result) async {
    await Future.wait([
      _storage.write(key: tokenKey, value: result.token),
      _storage.write(key: idKey, value: result.user.id),
      _storage.write(key: nameKey, value: result.user.name),
      _storage.write(key: emailKey, value: result.user.email),
      _storage.write(key: roleKey, value: result.user.role),
    ]);
  }

  Future<AuthResult?> restoreSession() async {
    final values = await Future.wait([
      _storage.read(key: tokenKey),
      _storage.read(key: idKey),
      _storage.read(key: nameKey),
      _storage.read(key: emailKey),
      _storage.read(key: roleKey),
    ]);
    if (values.any((value) => value == null || value.isEmpty)) return null;
    return AuthResult(
      token: values[0]!,
      user: AuthUser(
        id: values[1]!,
        name: values[2]!,
        email: values[3]!,
        role: values[4]!,
      ),
    );
  }

  Future<void> clearSession() async {
    await Future.wait([
      _storage.delete(key: tokenKey),
      _storage.delete(key: idKey),
      _storage.delete(key: nameKey),
      _storage.delete(key: emailKey),
      _storage.delete(key: roleKey),
    ]);
  }
}
