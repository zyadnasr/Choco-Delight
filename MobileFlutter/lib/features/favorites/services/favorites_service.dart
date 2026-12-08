import '../../../core/network/api_client.dart';
import '../../catalog/models/catalog_models.dart';

class FavoritesService {
  FavoritesService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<ProductModel>> list(String token) async {
    final result = await _client.getJson('/me/favorites', token: token);
    return (result as List)
        .map((item) => ProductModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(String token, String productId) async {
    await _client.postJson('/me/favorites', {
      'productId': productId,
    }, token: token);
  }

  Future<void> remove(String token, String productId) async {
    await _client.deleteJson('/me/favorites/$productId', token: token);
  }
}
