import '../../../core/network/api_client.dart';

class SavedAddress {
  const SavedAddress({
    required this.label,
    required this.city,
    required this.street,
    required this.building,
    required this.details,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> json) => SavedAddress(
    label: json['label'] as String? ?? 'Home',
    city: json['city'] as String? ?? '',
    street: json['street'] as String? ?? '',
    building: json['building'] as String? ?? '',
    details: json['details'] as String? ?? '',
  );

  final String label;
  final String city;
  final String street;
  final String building;
  final String details;

  String get display => [
    city,
    street,
    building,
    details,
  ].where((part) => part.trim().isNotEmpty).join(', ');
}

class AddressService {
  AddressService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<SavedAddress>> fetchAddresses(String token) async {
    final json = await _client.getJson('/me/addresses', token: token);
    return (json as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(SavedAddress.fromJson)
        .toList();
  }

  Future<SavedAddress> saveAddress({
    required String label,
    required String city,
    required String street,
    required String building,
    String details = '',
    required String token,
  }) async {
    final json = await _client.putJson(
      '/me/addresses/${Uri.encodeComponent(label)}',
      {
        'city': city,
        'street': street,
        'building': building,
        'details': details,
      },
      token: token,
    );
    return SavedAddress.fromJson(json as Map<String, dynamic>);
  }
}
