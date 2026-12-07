// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product.dart';
import '../bloc/cart_bloc.dart';
import '../widgets/product_image.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartBloc>().state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cart'),
        actions: [
          if (cart.items.isNotEmpty)
            IconButton(
              tooltip: 'Clear All',
              onPressed: () =>
                  context.read<CartBloc>().add(const ClearCartEvent()),
              icon: const Icon(Icons.delete_sweep),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? const Center(child: Text('Your cart is empty'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...cart.items.map(
                  (item) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 60,
                                height: 70,
                                child: ProductImage(
                                  url: item.product.imageUrl,
                                  title: item.product.title,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.product.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('${money(item.product.price)} each'),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Decrease quantity',
                                onPressed: () => context.read<CartBloc>().add(
                                  ChangeQuantityEvent(item.product.id, -1),
                                ),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('${item.quantity}'),
                              IconButton(
                                tooltip: 'Increase quantity',
                                onPressed: () => context.read<CartBloc>().add(
                                  AddProductEvent(item.product),
                                ),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                              Text(money(item.total)),
                              IconButton(
                                tooltip: 'Remove item',
                                onPressed: () => context.read<CartBloc>().add(
                                  RemoveProductEvent(item.product.id),
                                ),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (cart.items.isNotEmpty)
                Text(
                  'Total: ${money(cart.totalAmount)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              Text(
                cart.saving
                    ? 'Saving cart…'
                    : cart.storageError ??
                          cart.loadWarning ??
                          'Cart saved on this device',
              ),
              if (cart.storageError != null)
                TextButton(
                  onPressed: cart.saving
                      ? null
                      : () => context.read<CartBloc>().add(
                          const RetryCartSaveEvent(),
                        ),
                  child: const Text('Retry saving'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
