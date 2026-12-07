import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:convert';

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sneaker_app/data/products.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:sneaker_app/screens/store_screen.dart';
import 'package:sneaker_app/services/product_service.dart';

void main() {
  testWidgets('API and sneakers are separate tabs with one shared cart', (
    tester,
  ) async {
    final cart = CartBloc();
    addTearDown(cart.close);
    final service = ProductService(
      get: (_) async => http.Response(
        jsonEncode([
          {
            'id': 1,
            'title': 'API test product',
            'price': 10,
            'image': '',
            'category': 'API',
          },
        ]),
        200,
      ),
    );
    await tester.pumpWidget(
      BlocProvider.value(
        value: cart,
        child: MaterialApp(home: StoreScreen(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('API test product'), findsOneWidget);
    expect(find.text(sneakerProducts.first.title), findsNothing);
    await tester.tap(find.text('Add to Cart').first);
    await tester.tap(find.text('Sneakers'));
    await tester.pumpAndSettle();
    expect(find.text('API test product'), findsNothing);
    expect(find.text(sneakerProducts.first.title), findsOneWidget);
    await tester.tap(find.text('Add to Cart').first);
    expect(cart.state.itemCount, 2);
    expect(cart.state.items.map((item) => item.product.id).toSet(), {
      1,
      100001,
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('sneakers and local photographs work when API is offline', (
    tester,
  ) async {
    final service = ProductService(
      get: (_) async => throw http.ClientException('offline'),
    );
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => CartBloc(),
        child: MaterialApp(home: StoreScreen(service: service)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry Connection'), findsOneWidget);
    await tester.tap(find.text('Sneakers'));
    await tester.pumpAndSettle();
    expect(find.text(sneakerProducts.first.title), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage),
      findsWidgets,
    );
    await tester.tap(find.text('New arrivals'));
    await tester.pumpAndSettle();
    expect(find.text('Retry Connection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
