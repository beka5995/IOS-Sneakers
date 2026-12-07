import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:convert';

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/models/product.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:sneaker_app/screens/store_screen.dart';
import 'package:sneaker_app/services/product_cache.dart';
import 'package:sneaker_app/services/product_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const product = Product(
    id: 3,
    title: 'Saved shoes',
    price: 42.75,
    description: 'Description',
    category: 'shoes',
    imageUrl: '',
    rating: 4.5,
    reviewCount: 12,
  );

  test('cache survives reconstruction without losing product fields', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(ProductCache(prefs).read(), isNull);
    expect(await ProductCache(prefs).write([product]), true);
    await prefs.reload();
    expect(ProductCache(prefs).read()!.single.toJson(), product.toJson());
    expect(await ProductCache(prefs).write([]), true);
    expect(ProductCache(prefs).read(), isEmpty);
  });

  for (final bad in [
    '{broken',
    '[{}]',
    '[null]',
    jsonEncode([product.toJson(), product.toJson()]),
  ]) {
    test('invalid cache is ignored without overwriting it: $bad', () async {
      SharedPreferences.setMockInitialValues({ProductCache.key: bad});
      final prefs = await SharedPreferences.getInstance();
      expect(ProductCache(prefs).read(), isNull);
      expect(prefs.getString(ProductCache.key), bad);
    });
  }

  testWidgets('offline start uses saved products; Retry replaces cache', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      ProductCache.key: jsonEncode([product.toJson()]),
    });
    final prefs = await SharedPreferences.getInstance();
    var offline = true;
    final service = ProductService(
      get: (_) async {
        if (offline) throw http.ClientException('offline');
        return http.Response('[]', 200);
      },
    );
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => CartBloc(),
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: StoreScreen(service: service, cache: ProductCache(prefs)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved shoes'), findsOneWidget);
    expect(find.textContaining('Showing saved catalog'), findsOneWidget);
    offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Catalog is Empty'), findsOneWidget);
    expect(find.textContaining('Showing saved catalog'), findsNothing);
    expect(ProductCache(prefs).read(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
