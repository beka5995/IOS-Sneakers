import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/models/product.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const shoes = Product(
    id: 1,
    title: 'Shoes',
    price: 12.25,
    description: 'Everyday shoes',
    category: 'shoes',
    imageUrl: '',
    rating: 4,
    reviewCount: 3,
  );

  test(
    'rapid cart edits restore quantities, badges and totals after restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = CartBloc(preferences: prefs);
      first.add(AddProductEvent(shoes));
      first.add(AddProductEvent(shoes));
      await first.settled;
      first.add(ChangeQuantityEvent(first.state.items.single.product.id, 3));
      first.add(ChangeQuantityEvent(first.state.items.single.product.id, -1));
      await first.settled;
      expect(first.state.saving, false);
      expect(first.state.storageError, isNull);
      first.close();
      await prefs.reload();
      final restored = CartBloc(preferences: prefs);
      expect(restored.state.itemCount, 4);
      expect(restored.state.totalAmount, 49.0);
      expect(restored.state.items.single.product.toJson(), shoes.toJson());
      restored.add(const ClearCartEvent());
      await restored.settled;
      restored.close();
      final cleared = CartBloc(preferences: prefs);
      expect(cleared.state.itemCount, 0);
      expect(cleared.state.totalAmount, 0);
      cleared.close();
    },
  );

  test('invalid saved cart does not crash or overwrite the original', () async {
    SharedPreferences.setMockInitialValues({CartBloc.storageKey: '{broken'});
    final prefs = await SharedPreferences.getInstance();
    final cart = CartBloc(preferences: prefs);
    expect(cart.state.items, isEmpty);
    expect(cart.state.loadWarning, isNotNull);
    expect(prefs.getString(CartBloc.storageKey), '{broken');
    cart.close();
  });

  test('invalid quantities and duplicate IDs cannot corrupt totals', () async {
    SharedPreferences.setMockInitialValues({
      CartBloc.storageKey: jsonEncode([
        {'product': shoes.toJson(), 'quantity': -1},
        {'product': shoes.toJson(), 'quantity': 2},
        {'product': shoes.toJson(), 'quantity': 100},
      ]),
    });
    final cart = CartBloc(preferences: await SharedPreferences.getInstance());
    expect(cart.state.itemCount, 2);
    expect(cart.state.totalAmount, 24.5);
    expect(cart.state.loadWarning, isNotNull);
    cart.close();
  });
}
