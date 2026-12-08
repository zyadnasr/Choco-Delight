import '../../../core/network/api_client.dart';

class Preferences {
  const Preferences({
    required this.language,
    required this.theme,
    required this.notifications,
  });

  factory Preferences.fromJson(Map<String, dynamic> json) => Preferences(
    language: json['language'] as String? ?? 'en',
    theme: json['theme'] as String? ?? 'light',
    notifications: json['notifications'] as bool? ?? true,
  );

  final String language;
  final String theme;
  final bool notifications;
}

class PreferencesService {
  PreferencesService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<Preferences> fetch(String token) async {
    final json = await _client.getJson('/me/preferences', token: token);
    return Preferences.fromJson(json as Map<String, dynamic>);
  }

  Future<Preferences> update(
    String token, {
    String? language,
    String? theme,
    bool? notifications,
  }) async {
    final payload = <String, dynamic>{};
    if (language != null) payload['language'] = language;
    if (theme != null) payload['theme'] = theme;
    if (notifications != null) payload['notifications'] = notifications;
    final json = await _client.patchJson(
      '/me/preferences',
      payload,
      token: token,
    );
    return Preferences.fromJson(json as Map<String, dynamic>);
  }
}
