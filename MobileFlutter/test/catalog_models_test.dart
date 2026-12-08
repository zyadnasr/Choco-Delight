import 'package:choco_delight_mobile/features/catalog/models/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses the shared catalog response', () {
    final catalog = CatalogData.fromJson({
      'categories': [
        {
          'id': 'cat-1',
          'slug': 'dark-bars',
          'name': 'Dark bars',
          'image': 'dark-bars.png',
        },
      ],
      'products': [
        {
          'id': 'product-1',
          'slug': 'dark-70',
          'title': '70% Dark Chocolate Bars',
          'price': 415,
          'category': {'id': 'cat-1', 'slug': 'dark-bars', 'name': 'Dark bars'},
          'maker': {
            'id': 'maker-1',
            'slug': 'best-maker',
            'name': 'Best maker',
          },
        },
      ],
    });

    expect(catalog.categories.single.name, 'Dark bars');
    expect(catalog.products.single.price, 415);
    expect(catalog.products.single.category?.slug, 'dark-bars');
    expect(catalog.products.single.maker?.slug, 'best-maker');
  });
}
