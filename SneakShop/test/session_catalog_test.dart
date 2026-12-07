import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/providers/vault_provider.dart';
import 'package:sneaker_app/services/product_service.dart';
import 'package:sneaker_app/models/product.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'The cloud envelope excludes cleats and keeps photos after JSON roundtrip',
    () async {
      final service = ProductService(
        get: (_) async => http.Response(
          jsonEncode({
            'products': [
              {
                'id': 88,
                'category': 'mens-shoes',
                'title': 'Air Jordan',
                'price': 149,
                'rating': 4.7,
                'images': ['https://example.test/a', 'https://example.test/b'],
                'reviews': [{}],
              },
              {'id': 89, 'category': 'mens-shoes', 'title': 'Baseball cleats'},
            ],
          }),
          200,
        ),
      );
      final p = (await service.fetchProducts()).single;
      expect(p.price, 149.0);
      expect(p.reviewCount, 1);
      expect(Product.fromJson(p.toJson()).photos, hasLength(2));
    },
  );
  test('Saved shoes restore for the same account', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(
      await VaultProvider(prefs, accountId: 'A').toggleFavorite(88),
      isTrue,
    );
    expect(VaultProvider(prefs, accountId: 'A').favoriteIds, contains(88));
    expect(VaultProvider(prefs, accountId: 'B').favoriteIds, isEmpty);
  });
}
