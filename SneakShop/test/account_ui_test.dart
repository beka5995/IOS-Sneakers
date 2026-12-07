import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sneaker_app/bloc/auth_cubit.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sneaker_app/providers/auth_provider.dart';
import 'package:sneaker_app/screens/registration_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'registration, sign-in, profile and logout work on an iPhone-sized screen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      final auth = AuthProvider(
        kdf: Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 1000, bits: 256),
      );
      await auth.initialize();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => AuthCubit(auth, delay: Duration.zero),
              ),
              BlocProvider(create: (_) => CartBloc()),
            ],
            child: MaterialApp(
              theme: ThemeData(platform: TargetPlatform.iOS),
              home: const RegistrationScreen(),
            ),
          ),
        ),
      );
      Future<void> fill(String label, String value) async {
        final field = find.widgetWithText(TextFormField, label);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }

      await fill('Full Name', 'Damir');
      await fill('Email', 'damir@example.com');
      await fill('Password', 'password123');
      await fill('Confirm Password', 'password123');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('loginEmail')),
        'damir@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('loginPassword')),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My account / Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Hello, Damir'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Profile name'),
        'New Name',
      );
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();
      expect(auth.user!.name, 'New Name');
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(auth.user, isNull);
      expect(find.byKey(const ValueKey('loginEmail')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
