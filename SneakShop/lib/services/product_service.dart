import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';

typedef ProductGet = Future<http.Response> Function(Uri uri);

class ProductLoadException implements Exception {
  final String message;
  final int? statusCode;
  const ProductLoadException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ProductService {
  final ProductGet _get;
  final Duration timeout;
  ProductService({ProductGet? get, this.timeout = const Duration(seconds: 10)})
    : _get = get ?? ((uri) => http.get(uri));

  static final endpoint = Uri.parse(
    'https://dummyjson.com/products/category/mens-shoes',
  );

  Future<List<Product>> fetchProducts() async {
    try {
      final response = await _get(endpoint).timeout(timeout);
      if (response.statusCode != 200) {
        final message = switch (response.statusCode) {
          404 => 'Products were not found (HTTP 404). Please try again.',
          500 => 'The server has a problem (HTTP 500). Please try again later.',
          403 =>
            'The server refused access (HTTP 403). Please try again later.',
          _ => 'The server returned HTTP ${response.statusCode}. Please retry.',
        };
        throw ProductLoadException(message, statusCode: response.statusCode);
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final decoded = body is Map ? body['products'] : body;
      if (decoded is! List) {
        throw const FormatException('Expected a product list');
      }
      final products = <Product>[];
      final seen = <int>{};
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid product');
        }
        if (item['category'] == 'mens-shoes' &&
            !RegExp(
              'sneaker|trainer|jordan|running',
              caseSensitive: false,
            ).hasMatch("${item['title']} ${item['description']}")) {
          continue;
        }
        final product = Product.fromJson(item);
        // Unique IDs are necessary for Hero and Dismissible keys.
        if (product.id <= 0 || !seen.add(product.id)) {
          throw const FormatException('Missing or duplicate product ID');
        }
        products.add(product);
      }
      return products;
    } on TimeoutException {
      throw const ProductLoadException(
        'The request took longer than 10 seconds. Check your connection and retry.',
      );
    } on http.ClientException {
      throw const ProductLoadException(
        'Unable to connect. Check your internet connection and retry.',
      );
    } on FormatException {
      throw const ProductLoadException(
        'The server sent invalid product data. Please try again.',
      );
    } on ProductLoadException {
      rethrow;
    } catch (_) {
      throw const ProductLoadException(
        'Could not load products. Check your connection and retry.',
      );
    }
  }
}
