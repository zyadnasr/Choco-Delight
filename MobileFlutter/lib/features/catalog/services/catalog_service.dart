import '../../../core/network/api_client.dart';
import '../models/catalog_models.dart';

class CatalogService {
  CatalogService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<CatalogData> fetchCatalog() async {
    final json = await _client.getJson('/catalog');
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Catalog response is invalid');
    }
    return CatalogData.fromJson(json);
  }

  Future<ProductModel> fetchProduct(String slug) async {
    final json = await _client.getJson(
      '/products/${Uri.encodeComponent(slug)}',
    );
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Product response is invalid');
    }
    return ProductModel.fromJson(json);
  }
}
