class CatalogData {
  const CatalogData({required this.categories, required this.products});

  factory CatalogData.fromJson(Map<String, dynamic> json) => CatalogData(
    categories: (json['categories'] as List<dynamic>? ?? [])
        .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
        .toList(),
    products: (json['products'] as List<dynamic>? ?? [])
        .map((item) => ProductModel.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final List<CategoryModel> categories;
  final List<ProductModel> products;
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.slug,
    required this.name,
    this.image,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    id: json['id'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    name: json['name'] as String? ?? '',
    image: json['image'] as String?,
  );

  final String id;
  final String slug;
  final String name;
  final String? image;
}

class ProductModel {
  const ProductModel({
    required this.id,
    required this.slug,
    required this.title,
    required this.price,
    this.image,
    this.description,
    this.category,
    this.maker,
    this.requiresMinimumApproval = false,
    this.moq = 1,
    this.rating = 0,
    this.compareAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    id: json['id'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    title: json['title'] as String? ?? '',
    price: (json['price'] as num?)?.toInt() ?? 0,
    image: json['image'] as String?,
    description: json['description'] as String?,
    category: json['category'] is Map<String, dynamic>
        ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
        : null,
    maker: json['maker'] is Map<String, dynamic>
        ? MakerModel.fromJson(json['maker'] as Map<String, dynamic>)
        : null,
    requiresMinimumApproval:
        json['requiresMinimumApproval'] as bool? ??
        json['isWholesale'] as bool? ??
        false,
    moq: (json['moq'] as num?)?.toInt() ?? 1,
    rating: (json['rating'] as num?)?.toDouble() ?? 0,
    compareAt: (json['compareAt'] as num?)?.toInt(),
  );

  final String id;
  final String slug;
  final String title;
  final int price;
  final String? image;
  final String? description;
  final CategoryModel? category;
  final MakerModel? maker;
  final bool requiresMinimumApproval;
  final int moq;
  final double rating;
  final int? compareAt;
}

class MakerModel {
  const MakerModel({
    required this.id,
    required this.slug,
    required this.name,
    this.image,
  });

  factory MakerModel.fromJson(Map<String, dynamic> json) => MakerModel(
    id: json['id'] as String? ?? '',
    slug: json['slug'] as String? ?? '',
    name: json['name'] as String? ?? '',
    image: json['image'] as String?,
  );

  final String id;
  final String slug;
  final String name;
  final String? image;
}
