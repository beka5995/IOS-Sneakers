// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product.dart';
import '../providers/vault_provider.dart';
import '../bloc/cart_bloc.dart';
import '../widgets/product_image.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final bool saved;
  final VoidCallback onFavorite;
  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.saved,
    required this.onFavorite,
  });
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _pageController = PageController();
  int _page = 0;
  late bool _saved;
  int get _photoCount =>
      widget.product.photos.isEmpty ? 3 : widget.product.photos.length;
  String _caption(int page) => widget.product.photos.isEmpty
      ? const ['Full image', 'Zoom ×1.35', 'Zoom ×1.7'][page]
      : 'Photo ${page + 1}';

  @override
  void initState() {
    super.initState();
    _saved = widget.saved;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Share product',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SelectableText(
                widget.product.deepLink,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy link'),
                onPressed: () async {
                  try {
                    await Clipboard.setData(
                      ClipboardData(text: widget.product.deepLink),
                    );
                    if (!sheetContext.mounted || !mounted) {
                      return;
                    }
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link copied')),
                    );
                  } catch (_) {
                    if (!mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not copy. Select the link and copy it manually.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final saved =
        context.watch<VaultProvider?>()?.favoriteIds.contains(p.id) ?? _saved;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product details'),
        actions: [
          IconButton(
            tooltip: 'Share product',
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: saved ? 'Remove bookmark' : 'Save bookmark',
            onPressed: () {
              setState(() => _saved = !_saved);
              widget.onFavorite();
            },
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 300,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Stack(
                      children: [
                        Hero(
                          tag: p.heroTag,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: _photoCount,
                            onPageChanged: (page) =>
                                setState(() => _page = page),
                            itemBuilder: (context, index) => ClipRect(
                              child: Transform.scale(
                                scale: p.photos.isEmpty
                                    ? const [1.0, 1.35, 1.7][index]
                                    : 1.0,
                                child: Padding(
                                  padding: const EdgeInsets.all(28),
                                  child: ProductImage(
                                    url: p.photos.isEmpty
                                        ? p.imageUrl
                                        : p.photos[index],
                                    title: p.title,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Chip(
                            label: Text('${_page + 1} / $_photoCount'),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          bottom: 0,
                          child: IconButton(
                            tooltip: 'Previous image',
                            onPressed: _page == 0
                                ? null
                                : () => _pageController.previousPage(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeInOut,
                                  ),
                            icon: const Icon(Icons.chevron_left),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: IconButton(
                            tooltip: 'Next image',
                            onPressed: _page == _photoCount - 1
                                ? null
                                : () => _pageController.nextPage(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeInOut,
                                  ),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        _photoCount,
                        (index) => Semantics(
                          label: 'View ${index + 1}',
                          selected: _page == index,
                          button: true,
                          child: GestureDetector(
                            onTap: () => _pageController.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeInOut,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: _page == index ? 24 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _page == index
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      _caption(_page),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    p.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        money(p.price),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        p.reviewCount == 0
                            ? 'No ratings yet'
                            : '★ ${p.rating.toStringAsFixed(1)} · ${p.reviewCount} reviews',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Chip(label: Text(p.category)),
                  const SizedBox(height: 20),
                  const Text(
                    'About this product',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.description,
                    style: const TextStyle(fontSize: 16, height: 1.6),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    context.read<CartBloc>().add(AddProductEvent(p));
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${p.title} added to cart')),
                    );
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Add to Cart'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
