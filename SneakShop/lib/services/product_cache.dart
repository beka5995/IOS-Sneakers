import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

class ProductCache {
  static const key = 'sneaker_catalog_v2';
  final SharedPreferences preferences;
  ProductCache(this.preferences);

  List<Product>? read() {
    try {
      final raw = preferences.getString(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      final products = <Product>[];
      final ids = <int>{};
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) return null;
        final product = Product.fromJson(item);
        if (product.id <= 0 || !ids.add(product.id)) return null;
        products.add(product);
      }
      return products;
    } catch (_) {
      return null;
    }
  }

  Future<bool> write(List<Product> products) async {
    try {
      return await preferences.setString(
        key,
        jsonEncode(products.map((product) => product.toJson()).toList()),
      );
    } catch (_) {
      return false;
    }
  }
}
