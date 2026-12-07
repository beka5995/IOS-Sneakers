// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/bloc/auth_cubit.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:sneaker_app/providers/auth_provider.dart';
import 'package:sneaker_app/data/products.dart';
import 'package:sneaker_app/main.dart';
import 'package:sneaker_app/screens/account_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AuthProvider accounts;
  late String fixturePassword;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    accounts = AuthProvider(
      kdf: Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 1000, bits: 256),
    );
    await accounts.initialize();
    fixturePassword = 'test-${DateTime.now().microsecondsSinceEpoch}';
    await accounts.register('Student', 'student@example.test', fixturePassword);
  });
  tearDown(() => accounts.dispose());
  test(
    'AuthCubit emits loading then error and supports a successful retry',
    () async {
      final cubit = AuthCubit(accounts, delay: Duration.zero);
      final seen = <AuthState>[];
      final subscription = cubit.stream.listen(seen.add);
      expect(cubit.state, const AuthInitial());
      await cubit.login('student@example.test', 'wrong');
      await cubit.login('student@example.test', fixturePassword);
      await Future<void>.delayed(Duration.zero);
      expect(seen.map((s) => s.runtimeType), [
        AuthLoading,
        AuthError,
        AuthLoading,
        AuthSuccess,
      ]);
      expect(cubit.state, const AuthSuccess('Student', 'student@example.test'));
      await cubit.logout();
      expect(cubit.state, const AuthInitial());
      await subscription.cancel();
      await cubit.close();
    },
  );
  test('duplicate login taps do not start parallel authentication', () async {
    final cubit = AuthCubit(accounts, delay: const Duration(milliseconds: 10));
    final first = cubit.login('student@example.test', fixturePassword);
    await cubit.login('student@example.test', 'wrong');
    await first;
    expect(cubit.state, isA<AuthSuccess>());
    await cubit.close();
  });
  test(
    'cart snapshots are immutable and old totals survive later events',
    () async {
      final bloc = CartBloc();
      final product = sneakerProducts.first;
      bloc.add(AddProductEvent(product));
      await bloc.settled;
      final old = bloc.state;
      bloc.add(AddProductEvent(product));
      await bloc.settled;
      expect(old.count, 1);
      expect(bloc.state.count, 2);
      expect(old.totalPrice, product.price);
      expect(bloc.state.totalPrice, product.price * 2);
      expect(() => old.items.clear(), throwsUnsupportedError);
      expect(old, CartState(items: old.items));
      bloc.add(RemoveProductEvent(product.id));
      await bloc.settled;
      expect(bloc.state.count, 0);
      bloc.add(AddProductEvent(product));
      bloc.add(const ClearCartEvent());
      await bloc.settled;
      expect(bloc.state.items, isEmpty);
      await bloc.close();
    },
  );
  testWidgets(
    'BlocConsumer replaces button with spinner and shows red floating error',
    (tester) async {
      final cubit = AuthCubit(accounts);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: accounts,
          child: BlocProvider.value(
            value: cubit,
            child: const MaterialApp(home: AccountScreen()),
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('loginEmail')),
        'student@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('loginPassword')),
        'wrong',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Sign in'), findsNothing);
      await tester.pumpAndSettle();
      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.backgroundColor, Colors.red);
      expect(bar.behavior, SnackBarBehavior.floating);
      expect(find.text('Email or password is incorrect.'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await cubit.close();
    },
  );
  testWidgets(
    'real root keeps login listener alive and switches account cart',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: accounts,
          child: BlocProvider(
            create: (_) => AuthCubit(accounts, delay: Duration.zero),
            child: SessionScope(preferences: prefs),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('loginEmail')),
        'student@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('loginPassword')),
        fixturePassword,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('SNEAKSHOP'), findsOneWidget);
      final context = tester.element(find.text('SNEAKSHOP'));
      expect(accounts.user, isNotNull);
      expect(context.read<CartBloc>().accountId, accounts.user!.id);
      expect(find.byType(AccountScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
