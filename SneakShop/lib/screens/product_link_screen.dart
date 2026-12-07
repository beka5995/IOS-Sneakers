// Keep the course Material API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/products.dart';
import '../models/product.dart';
import '../providers/vault_provider.dart';
import '../services/product_cache.dart';
import '../services/product_service.dart';
import 'detail_screen.dart';

class ProductLinkScreen extends StatefulWidget {
  const ProductLinkScreen({super.key, required this.id, required this.cache});
  final int? id;
  final ProductCache cache;
  @override
  State<ProductLinkScreen> createState() => _ProductLinkScreenState();
}

class _ProductLinkScreenState extends State<ProductLinkScreen> {
  late Future<Product?> result = resolve();
  Future<Product?> resolve() async {
    if (widget.id == null) return null;
    for (final item in [...sneakerProducts, ...?widget.cache.read()]) {
      if (item.id == widget.id) return item;
    }
    final products = await ProductService().fetchProducts();
    return products.where((p) => p.id == widget.id).firstOrNull;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Product?>(
    future: result,
    builder: (context, snapshot) {
      final product = snapshot.data;
      if (product != null) {
        final vault = context.watch<VaultProvider>();
        return ProductDetailScreen(
          product: product,
          saved: vault.favoriteIds.contains(product.id),
          onFavorite: () => vault.toggleFavorite(product.id),
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Product')),
        body: Center(
          child: snapshot.connectionState != ConnectionState.done
              ? const CircularProgressIndicator()
              : snapshot.hasError
              ? TextButton(
                  onPressed: () => setState(() => result = resolve()),
                  child: const Text('Connection failed · Retry'),
                )
              : const Text('Product not found'),
        ),
      );
    },
  );
}
