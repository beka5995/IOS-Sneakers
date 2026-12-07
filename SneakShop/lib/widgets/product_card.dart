// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product.dart';
import '../bloc/cart_bloc.dart';
import 'product_image.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final bool saved;
  final VoidCallback onOpen;
  final VoidCallback onFavorite;
  const ProductCard({
    super.key,
    required this.product,
    required this.saved,
    required this.onOpen,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartBloc>().state;
    final inCart = cart.isInCart(product.id);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: product.heroTag,
                      child: ProductImage(
                        url: product.imageUrl,
                        title: product.title,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton.filledTonal(
                        tooltip: saved ? 'Remove bookmark' : 'Save bookmark',
                        onPressed: onFavorite,
                        icon: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_border,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                product.reviewCount == 0
                    ? 'No ratings yet'
                    : '★ ${product.rating.toStringAsFixed(1)} (${product.reviewCount})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                money(product.price),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: () => context.read<CartBloc>().add(
                    inCart
                        ? RemoveProductEvent(product.id)
                        : AddProductEvent(product),
                  ),
                  child: Text(inCart ? 'Remove from cart' : 'Add to Cart'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
