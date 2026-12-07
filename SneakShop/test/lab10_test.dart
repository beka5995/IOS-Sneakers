import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';
import 'dart:convert';

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:sneaker_app/models/product.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:sneaker_app/services/product_service.dart';
import 'package:sneaker_app/screens/store_screen.dart';
import 'package:sneaker_app/screens/detail_screen.dart';

Map<String, dynamic> jsonProduct({int id = 1, num price = 15}) => {
  'id': id,
  'title': 'Cloud product $id',
  'price': price,
  'description': 'A product with a complete description.',
  'category': 'electronics',
  'image': '',
  'rating': {'rate': 4, 'count': 12},
};

Widget app(Widget screen) => BlocProvider(
  create: (_) => CartBloc(),
  child: MaterialApp(home: screen),
);

void main() {
  group('JSON model', () {
    test('int and double prices become double', () {
      expect(Product.fromJson(jsonProduct()).price, 15.0);
      expect(Product.fromJson(jsonProduct(price: 15.25)).price, 15.25);
      expect(Product.fromJson(jsonProduct()).rating, 4.0);
    });
    test('missing/null/wrong types use safe defaults', () {
      final product = Product.fromJson({'price': null, 'rating': 'wrong'});
      expect(product.price, 0.0);
      expect(product.rating, 0.0);
      expect(product.reviewCount, 0);
      expect(product.title, 'Untitled product');
      expect(product.description, isNotEmpty);
    });
    test('numeric strings and invalid numbers are handled', () {
      final product = Product.fromJson({
        'price': '29.95',
        'rating': {'rate': 9, 'count': '5'},
      });
      expect(product.price, 29.95);
      expect(product.rating, 5);
      expect(product.reviewCount, 5);
      expect(Product.fromJson({'price': double.nan}).price, 0);
      expect(Product.fromJson({'price': -10}).price, 0);
    });
    test('deep link and Hero tag use product ID', () {
      final product = Product.fromJson(jsonProduct(id: 7));
      expect(product.deepLink, 'narxoz://store/product/7');
      expect(product.heroTag, 'product_image_7');
      expect(money(15.5), r'$15.50');
    });
  });

  group('HTTP service', () {
    test('200 parses the required endpoint', () async {
      final service = ProductService(
        get: (uri) async {
          expect(
            uri.toString(),
            'https://dummyjson.com/products/category/mens-shoes',
          );
          return http.Response(jsonEncode([jsonProduct()]), 200);
        },
      );
      expect((await service.fetchProducts()).single.title, 'Cloud product 1');
    });
    for (final status in [404, 500, 403, 503]) {
      test('HTTP $status produces a meaningful error', () async {
        final service = ProductService(
          get: (_) async => http.Response('', status),
        );
        await expectLater(
          service.fetchProducts(),
          throwsA(
            isA<ProductLoadException>()
                .having((e) => e.statusCode, 'status code', status)
                .having((e) => e.message, 'message', contains('$status')),
          ),
        );
      });
    }
    test('default timeout is ten seconds', () {
      expect(ProductService().timeout, const Duration(seconds: 10));
    });
    test('timeout does not hang', () async {
      final service = ProductService(
        timeout: const Duration(milliseconds: 5),
        get: (_) => Completer<http.Response>().future,
      );
      await expectLater(
        service.fetchProducts(),
        throwsA(
          isA<ProductLoadException>().having(
            (e) => e.message,
            'message',
            contains('longer than'),
          ),
        ),
      );
    });
    test('offline ClientException is caught', () async {
      final service = ProductService(
        get: (_) async => throw http.ClientException('offline'),
      );
      await expectLater(
        service.fetchProducts(),
        throwsA(
          isA<ProductLoadException>().having(
            (e) => e.message,
            'message',
            contains('internet connection'),
          ),
        ),
      );
    });
    for (final body in [
      'not json',
      '{}',
      '[null]',
      '[{}]',
      jsonEncode([jsonProduct(), jsonProduct()]),
    ]) {
      test('invalid JSON or IDs are rejected: $body', () async {
        final service = ProductService(
          get: (_) async => http.Response(body, 200),
        );
        await expectLater(
          service.fetchProducts(),
          throwsA(isA<ProductLoadException>()),
        );
      });
    }
    test('empty server list is valid', () async {
      final service = ProductService(
        get: (_) async => http.Response('[]', 200),
      );
      expect(await service.fetchProducts(), isEmpty);
    });
  });

  test('cart retains decimal prices and quantity totals', () async {
    final cart = CartBloc();
    final product = Product.fromJson(jsonProduct(price: 12.25));
    cart.add(AddProductEvent(product));
    cart.add(AddProductEvent(product));
    await cart.settled;
    expect(cart.state.itemCount, 2);
    expect(cart.state.totalAmount, 24.5);
    cart.add(ChangeQuantityEvent(cart.state.items.single.product.id, -1));
    await cart.settled;
    expect(cart.state.totalAmount, 12.25);
    cart.add(const ClearCartEvent());
    await cart.settled;
    expect(cart.state.itemCount, 0);
    cart.close();
  });

  testWidgets('loading -> error -> retry -> success', (tester) async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final service = ProductService(
      get: (_) {
        calls++;
        return calls == 1
            ? pending.future
            : Future.value(http.Response(jsonEncode([jsonProduct()]), 200));
      },
    );
    await tester.pumpWidget(app(StoreScreen(service: service)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.completeError(http.ClientException('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Retry Connection'), findsOneWidget);
    await tester.tap(find.text('Retry Connection'));
    await tester.pumpAndSettle();
    expect(find.text('Cloud product 1'), findsOneWidget);
    expect(calls, 2);
    expect(
      find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.vertical,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('pull-to-refresh makes another request; offline recovery', (
    tester,
  ) async {
    var offline = false;
    var calls = 0;
    final service = ProductService(
      get: (_) async {
        calls++;
        if (offline) throw http.ClientException('offline');
        return http.Response(jsonEncode([jsonProduct()]), 200);
      },
    );
    await tester.pumpWidget(app(StoreScreen(service: service)));
    await tester.pumpAndSettle();
    offline = true;
    await tester.drag(
      find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.vertical,
      ),
      const Offset(0, 400),
    );
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Retry Connection'), findsOneWidget);
    offline = false;
    await tester.tap(find.text('Retry Connection'));
    await tester.pumpAndSettle();
    expect(calls, 3);
    expect(find.text('Cloud product 1'), findsOneWidget);
  });

  testWidgets('Hero navigation, carousel, share copy, and Add to Cart', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final service = ProductService(
      get: (_) async => http.Response(jsonEncode([jsonProduct()]), 200),
    );
    await tester.pumpWidget(app(StoreScreen(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cloud product 1'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Hero && w.tag == 'product_image_1'),
      findsOneWidget,
    );
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.byType(AnimatedContainer), findsNWidgets(3));
    await tester.tap(find.byTooltip('Share product'));
    await tester.pumpAndSettle();
    expect(find.text('narxoz://store/product/1'), findsOneWidget);
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copied, 'narxoz://store/product/1');
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(ProductDetailScreen));
    expect(context.read<CartBloc>().state.count, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Cloud product 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(1024, 768)]) {
    testWidgets('list/grid/detail at $size with large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = ProductService(
        get: (_) async => http.Response(jsonEncode([jsonProduct()]), 200),
      );
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => CartBloc(),
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: StoreScreen(service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Switch to Grid'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Cloud product 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cloud product 1'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
