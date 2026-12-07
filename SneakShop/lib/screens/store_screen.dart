import 'dart:async';

import '../providers/vault_provider.dart';
import 'diary_screen.dart';

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product.dart';
import '../data/products.dart';
import '../bloc/cart_bloc.dart';
import '../services/product_service.dart';
import '../services/product_cache.dart';
import '../widgets/product_card.dart';
import '../widgets/product_tile.dart';
import 'cart_screen.dart';
import 'account_screen.dart';
import 'detail_screen.dart';
import 'registration_screen.dart';
import 'notes_screen.dart';

enum FeedState { loading, success, error }

class StoreScreen extends StatefulWidget {
  final ProductService? service;
  final ProductCache? cache;
  const StoreScreen({super.key, this.service, this.cache});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late final ProductService _service;
  List<Product> catalogProducts = [];
  List<Product> _localProducts = List.of(sneakerProducts);
  bool _showSneakers = false;
  List<Product> get _activeProducts =>
      _showSneakers ? _localProducts : catalogProducts;

  void _selectCatalog(int index) => setState(() {
    _showSneakers = index == 1;
    _category = 'All';
    _query = '';
    _debounce?.cancel();
    _searchController.clear();
  });

  Future<void> _refreshCatalog() async {
    if (_showSneakers) {
      setState(() => _localProducts = List.of(sneakerProducts));
    } else {
      await _loadProducts(refresh: true);
    }
  }

  final Set<int> _temporaryFavorites = {};
  Set<int> get favorites =>
      context.read<VaultProvider?>()?.favoriteIds ?? _temporaryFavorites;
  bool isGridView = false;
  int _tab = 0;
  String _query = '';
  String _category = 'All';
  Timer? _debounce;
  final _searchController = TextEditingController();

  List<Product> get _visible => _activeProducts
      .where(
        (p) =>
            (_tab != 1 || favorites.contains(p.id)) &&
            (_category == 'All' || p.category == _category) &&
            '${p.title} ${p.category}'.toLowerCase().contains(
              _query.toLowerCase(),
            ),
      )
      .toList();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  FeedState _state = FeedState.loading;
  String _error = '';
  String? _notice;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ProductService();
    _loadProducts();
  }

  Future<void> _loadProducts({bool refresh = false}) async {
    final request = ++_requestId;

    if (!refresh) {
      setState(() => _state = FeedState.loading);
    }
    try {
      final products = await _service.fetchProducts();
      if (!mounted || request != _requestId) {
        return;
      }
      final cached = await widget.cache?.write(products);
      if (!mounted || request != _requestId) return;
      setState(() {
        _notice = cached == false
            ? 'Products loaded, but could not be saved for offline use.'
            : null;
        catalogProducts = products;
        if (!_showSneakers && !products.any((p) => p.category == _category)) {
          _category = 'All';
        }
        _state = FeedState.success;
      });
    } on ProductLoadException catch (error) {
      if (!mounted || request != _requestId) {
        return;
      }
      final saved = widget.cache?.read();
      setState(() {
        _error = error.message;
        if (saved != null) {
          catalogProducts = saved;
          if (!_showSneakers && !saved.any((p) => p.category == _category)) {
            _category = 'All';
          }
          _notice = 'Could not refresh. Showing saved catalog; prices may have changed.';
          _state = FeedState.success;
        } else {
          _state = FeedState.error;
        }
      });
    }
  }

  void _toggleFavorite(Product product) {
    final vault = context.read<VaultProvider?>();
    if (vault != null) {
      vault.toggleFavorite(product.id).then((saved) {
        if (!saved && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save bookmark. Please retry.'),
            ),
          );
        }
      });
      return;
    }
    setState(() {
      if (!favorites.add(product.id)) {
        favorites.remove(product.id);
      }
    });
  }

  void _open(Product product) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(
          product: product,
          saved: favorites.contains(product.id),
          onFavorite: () => _toggleFavorite(product),
        ),
      ),
    );
  }

  void _dismiss(Product product) {
    final generation = _requestId;
    final source = _activeProducts;
    final index = source.indexWhere((item) => item.id == product.id);
    if (index < 0) {
      return;
    }
    setState(() => source.removeAt(index));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${product.title} hidden'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            if (!mounted ||
                generation != _requestId ||
                (!identical(source, catalogProducts) &&
                    !identical(source, _localProducts)) ||
                source.any((item) => item.id == product.id)) {
              return;
            }
            setState(
              () =>
                  source.insert(index.clamp(0, source.length).toInt(), product),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<VaultProvider?>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SNEAKSHOP', style: TextStyle(fontSize: 16)),
          bottom: TabBar(
            onTap: _selectCatalog,
            tabs: const [
              Tab(text: 'New arrivals'),
              Tab(text: 'Sneakers'),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Account',
              onSelected: (value) => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => value == 'diary'
                      ? const DiaryScreen()
                      : value == 'register'
                      ? const RegistrationScreen()
                      : const AccountScreen(),
                ),
              ),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'account',
                  child: Text('My account / Sign in'),
                ),
                PopupMenuItem(value: 'register', child: Text('Create account')),
                PopupMenuItem(value: 'diary', child: Text('Photo diary')),
              ],
            ),
            IconButton(
              tooltip: 'Reload products',
              onPressed: _refreshCatalog,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: isGridView ? 'Switch to List' : 'Switch to Grid',
              onPressed: () => setState(() => isGridView = !isGridView),
              icon: Icon(isGridView ? Icons.view_list : Icons.grid_view),
            ),
            IconButton(
              tooltip: 'Open cart',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              ),
              icon: BlocBuilder<CartBloc, CartState>(
                builder: (context, cart) => Badge(
                  isLabelVisible: cart.count > 0,
                  label: Text('${cart.count}'),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (value) {
            if (value == 2) {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              );
            } else if (value == 3) {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const NotesScreen()),
              );
            } else {
              setState(() => _tab = value);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              label: 'Discover',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border),
              label: 'Favorites',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              label: 'Cart',
            ),
            NavigationDestination(
              icon: Icon(Icons.note_alt_outlined),
              label: 'Notes',
            ),
          ],
        ),
        body: SafeArea(
          child: switch (_showSneakers ? FeedState.success : _state) {
            FeedState.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            FeedState.error => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 64),
                    const SizedBox(height: 16),
                    const Text(
                      'Could not load products',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(_error, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _loadProducts(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry Connection'),
                    ),
                  ],
                ),
              ),
            ),
            FeedState.success => Column(
              children: [
                if (_notice != null && !_showSneakers)
                  Container(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(_notice!)),
                        TextButton(
                          onPressed: () => _loadProducts(refresh: true),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      _debounce?.cancel();
                      _debounce = Timer(
                        const Duration(milliseconds: 350),
                        () => setState(() => _query = value.trim()),
                      );
                    },
                    decoration: const InputDecoration(
                      hintText: 'Search products',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children:
                        [
                              'All',
                              ..._activeProducts.map((p) => p.category).toSet(),
                            ]
                            .map(
                              (category) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(category),
                                  selected: _category == category,
                                  onSelected: (_) =>
                                      setState(() => _category = category),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshCatalog,
                    child: _visible.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 24),
                              const Icon(Icons.inventory_2_outlined, size: 48),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  _activeProducts.isEmpty
                                      ? 'Catalog is Empty'
                                      : _tab == 1
                                      ? 'No matching favorites'
                                      : 'No matching products',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Center(
                                child: TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _query = '';
                                      _category = 'All';
                                      _debounce?.cancel();
                                      _searchController.clear();
                                    });
                                    if (_activeProducts.isEmpty) {
                                      _refreshCatalog();
                                    }
                                  },
                                  child: Text(
                                    _activeProducts.isEmpty
                                        ? 'Reload products'
                                        : 'Clear filters',
                                  ),
                                ),
                              ),
                            ],
                          )
                        : isGridView
                        ? _buildGrid()
                        : _buildList(),
                  ),
                ),
              ],
            ),
          },
        ),
      ),
    );
  }

  Widget _buildList() => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    itemCount: _visible.length,
    separatorBuilder: (_, index) =>
        const Divider(height: 1, indent: 16, endIndent: 16),
    itemBuilder: (context, index) {
      final product = _visible[index];
      return Dismissible(
        key: ValueKey(product.id),
        direction: DismissDirection.endToStart,
        background: Container(
          color: Colors.red,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        onDismissed: (_) => _dismiss(product),
        child: ProductTile(
          product: product,
          isSaved: favorites.contains(product.id),
          onTap: () => _open(product),
          onFavorite: () => _toggleFavorite(product),
        ),
      );
    },
  );

  Widget _buildGrid() => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < 380
          ? 1
          : constraints.maxWidth < 700
          ? 2
          : constraints.maxWidth < 1000
          ? 3
          : 4;
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisExtent: 340 + (scale - 1).clamp(0.0, 3.0) * 200,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _visible.length,
        itemBuilder: (context, index) {
          final product = _visible[index];
          return ProductCard(
            product: product,
            saved: favorites.contains(product.id),
            onOpen: () => _open(product),
            onFavorite: () => _toggleFavorite(product),
          );
        },
      );
    },
  );
}
