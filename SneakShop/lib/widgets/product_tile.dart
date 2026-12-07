// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product.dart';
import '../bloc/cart_bloc.dart';
import 'product_image.dart';

class ProductTile extends StatelessWidget {
  final Product product;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  const ProductTile({
    super.key,
    required this.product,
    required this.isSaved,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartBloc>().state;
    final inCart = cart.isInCart(product.id);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: product.heroTag,
              child: SizedBox(
                width: 76,
                height: 96,
                child: ProductImage(
                  url: product.imageUrl,
                  title: product.title,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.category,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.reviewCount == 0
                        ? 'No ratings yet'
                        : '★ ${product.rating.toStringAsFixed(1)} · ${product.reviewCount} reviews',
                  ),
                  Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        money(product.price),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        label: Text(inCart ? 'In Cart' : 'Add to Cart'),
                        onPressed: () => context.read<CartBloc>().add(
                          inCart
                              ? RemoveProductEvent(product.id)
                              : AddProductEvent(product),
                        ),
                        icon: Icon(
                          inCart ? Icons.shopping_bag : Icons.add_shopping_cart,
                        ),
                      ),
                      IconButton(
                        tooltip: isSaved ? 'Remove bookmark' : 'Save bookmark',
                        onPressed: onFavorite,
                        icon: Icon(
                          isSaved ? Icons.bookmark : Icons.bookmark_border,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
