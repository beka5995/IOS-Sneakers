import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:convert';

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:sneaker_app/screens/store_screen.dart';
import 'package:sneaker_app/screens/registration_screen.dart';
import 'package:sneaker_app/services/product_service.dart';

void main() {
  testWidgets('favorites, swipe undo and cart removal survive navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cart = CartBloc();
    addTearDown(cart.close);
    final service = ProductService(
      get: (_) async => http.Response(
        jsonEncode([
          {
            'id': 1,
            'title': 'Test product',
            'price': 12.25,
            'category': 'clothes',
            'image': '',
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
    await tester.tap(find.byTooltip('Save bookmark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Test product'), findsOneWidget);
    await tester.drag(find.byType(Dismissible), const Offset(-900, 0));
    await tester.pumpAndSettle();
    expect(find.text('Test product'), findsNothing);
    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('Test product'), findsOneWidget);
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    expect(cart.state.itemCount, 1);
    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove item'));
    await tester.pumpAndSettle();
    expect(cart.state.itemCount, 0);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Add to Cart'), findsOneWidget);
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
