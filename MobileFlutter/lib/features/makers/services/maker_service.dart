import '../../../core/network/api_client.dart';
import '../../catalog/models/catalog_models.dart';

class MakerDetails {
  const MakerDetails({
    required this.id,
    required this.slug,
    required this.name,
    required this.tagline,
    required this.description,
    required this.image,
    required this.rating,
    required this.products,
  });

  factory MakerDetails.fromJson(Map<String, dynamic> json) => MakerDetails(
    id: json['id'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    name: json['name'] as String? ?? '',
    tagline: json['tagline'] as String? ?? '',
    description: json['description'] as String? ?? '',
    image: json['image'] as String?,
    rating: (json['rating'] as num?)?.toDouble() ?? 0,
    products: (json['products'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ProductModel.fromJson)
        .toList(),
  );

  final String id;
  final String slug;
  final String name;
  final String tagline;
  final String description;
  final String? image;
  final double rating;
  final List<ProductModel> products;
}

class MakerService {
  MakerService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<MakerDetails>> fetchMakers() async {
    final json = await _client.getJson('/makers');
    return (json as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(MakerDetails.fromJson)
        .toList();
  }

  Future<MakerDetails> fetchMaker(String slug) async {
    final json = await _client.getJson('/makers/$slug');
    return MakerDetails.fromJson(json as Map<String, dynamic>);
  }
}
