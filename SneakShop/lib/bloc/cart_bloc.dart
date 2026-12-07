import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

abstract class CartEvent extends Equatable {
  const CartEvent();
  @override
  List<Object?> get props => [];
}

class AddProductEvent extends CartEvent {
  final Product product;
  const AddProductEvent(this.product);
  @override
  List<Object?> get props => [product];
}

class RemoveProductEvent extends CartEvent {
  final int productId;
  const RemoveProductEvent(this.productId);
  @override
  List<Object?> get props => [productId];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}

class ChangeQuantityEvent extends CartEvent {
  final int productId, delta;
  const ChangeQuantityEvent(this.productId, this.delta);
  @override
  List<Object?> get props => [productId, delta];
}

class RetryCartSaveEvent extends CartEvent {
  const RetryCartSaveEvent();
}

class _Saved extends CartEvent {
  final int revision;
  final String? error;
  const _Saved(this.revision, this.error);
  @override
  List<Object?> get props => [revision, error];
}

class CartState extends Equatable {
  final List<CartItem> items;
  final bool saving;
  final String? storageError, loadWarning;
  CartState({
    Iterable<CartItem> items = const [],
    this.saving = false,
    this.storageError,
    this.loadWarning,
  }) : items = List.unmodifiable(items);
  int get count => items.fold(0, (sum, item) => sum + item.quantity);
  double get totalPrice => items.fold(0.0, (sum, item) => sum + item.total);
  int get itemCount => count;
  double get totalAmount => totalPrice;
  bool isInCart(int id) => items.any((item) => item.product.id == id);
  @override
  List<Object?> get props => [
    items,
    totalPrice,
    count,
    saving,
    storageError,
    loadWarning,
  ];
}

class CartBloc extends Bloc<CartEvent, CartState> {
  static const storageKey = 'shopping_cart_v1';
  final SharedPreferences? preferences;
  final String? accountId;
  String get _key =>
      accountId == null ? storageKey : 'account_${accountId}_cart';
  Future<void> _pending = Future.value();
  int _revision = 0;
  Future<void> get settled async {
    // Allow queued events to reach their synchronous reducers first.
    await Future<void>.delayed(Duration.zero);
    await _pending;
    await Future<void>.delayed(Duration.zero);
  }

  CartBloc({this.preferences, this.accountId})
    : super(_restore(preferences, accountId)) {
    on<AddProductEvent>((event, emit) {
      final items = [...state.items];
      final index = items.indexWhere((i) => i.product.id == event.product.id);
      if (index < 0) {
        items.add(CartItem(product: event.product));
      } else {
        items[index] = CartItem(
          product: items[index].product,
          quantity: items[index].quantity + 1,
        );
      }
      _save(items, emit);
    });
    on<RemoveProductEvent>(
      (e, emit) =>
          _save(state.items.where((i) => i.product.id != e.productId), emit),
    );
    on<ClearCartEvent>((e, emit) => _save([], emit));
    on<ChangeQuantityEvent>(
      (e, emit) => _save([
        for (final item in state.items)
          if (item.product.id != e.productId)
            item
          else if (item.quantity + e.delta > 0)
            CartItem(product: item.product, quantity: item.quantity + e.delta),
      ], emit),
    );
    on<RetryCartSaveEvent>((e, emit) => _save(state.items, emit));
    on<_Saved>((e, emit) {
      if (e.revision == _revision) {
        emit(CartState(items: state.items, storageError: e.error));
      }
    });
  }
  static CartState _restore(SharedPreferences? preferences, String? accountId) {
    final key = accountId == null ? storageKey : 'account_${accountId}_cart';
    final items = <CartItem>[];
    String? warning;
    try {
      final raw = preferences?.getString(key);
      if (raw == null) return CartState();
      final data = jsonDecode(raw) as List;
      for (final row in data) {
        try {
          final product = Product.fromJson(
            Map<String, dynamic>.from(row['product'] as Map),
          );
          final quantity = row['quantity'];
          if (product.id <= 0 ||
              quantity is! int ||
              quantity <= 0 ||
              items.any((i) => i.product.id == product.id)) {
            throw const FormatException();
          }
          items.add(CartItem(product: product, quantity: quantity));
        } catch (_) {
          warning = 'Some saved cart items could not be restored.';
        }
      }
    } catch (_) {
      warning =
          'Saved cart could not be read. Add an item to start a new cart.';
    }
    return CartState(items: items, loadWarning: warning);
  }

  void _save(Iterable<CartItem> items, Emitter<CartState> emit) {
    final snapshot = CartState(items: items, saving: preferences != null);
    emit(snapshot);
    if (preferences == null) return;
    final revision = ++_revision;
    final encoded = jsonEncode(
      snapshot.items
          .map((i) => {'product': i.product.toJson(), 'quantity': i.quantity})
          .toList(),
    );
    _pending = _pending.then((_) async {
      String? error;
      try {
        if (!await preferences!.setString(_key, encoded)) {
          throw StateError('Write rejected');
        }
      } catch (_) {
        error = 'Cart could not be saved. Please retry before closing.';
      }
      if (!isClosed) add(_Saved(revision, error));
    });
  }
}
