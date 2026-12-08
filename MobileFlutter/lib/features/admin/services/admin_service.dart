import '../../../core/network/api_client.dart';

class AdminService {
  AdminService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<Map<String, dynamic>> dashboard(String token) async {
    final result = await _client.getJson('/admin/dashboard', token: token);
    return Map<String, dynamic>.from(result as Map);
  }

  Future<List<Map<String, dynamic>>> customers(String token) async {
    final result = await _client.getJson('/admin/customers', token: token);
    return (result as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> orders(String token) async {
    final result = await _client.getJson('/admin/orders', token: token);
    return (result as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> coupons(String token) async {
    final result = await _client.getJson('/admin/coupons', token: token);
    return (result as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createCoupon(
    String token, {
    required String code,
    required String type,
    required int value,
    int minOrder = 0,
    int? usageLimit,
  }) async {
    final result = await _client.postJson('/admin/coupons', {
      'code': code,
      'type': type,
      'value': value,
      'minOrder': minOrder,
      'usageLimit': usageLimit,
      'active': true,
    }, token: token);
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> loyaltyConfig(String token) async {
    final result = await _client.getJson('/admin/loyalty-config', token: token);
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> updateLoyaltyConfig(
    String token,
    Map<String, dynamic> values,
  ) async {
    final result = await _client.patchJson(
      '/admin/loyalty-config',
      values,
      token: token,
    );
    return Map<String, dynamic>.from(result as Map);
  }

  Future<List<Map<String, dynamic>>> products(String token) async {
    final result = await _client.getJson('/admin/products', token: token);
    return (result as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> updateProduct(
    String token,
    String id, {
    int? moq,
    bool? active,
    int? price,
  }) async {
    final values = <String, dynamic>{
      'moq': moq,
      'active': active,
      'price': price,
    }..removeWhere((_, value) => value == null);
    final result = await _client.patchJson(
      '/admin/products/$id',
      values,
      token: token,
    );
    return Map<String, dynamic>.from(result as Map);
  }
}
