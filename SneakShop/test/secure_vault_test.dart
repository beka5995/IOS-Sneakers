// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/widgets/secure_vault_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'mock token saves, restores and deletes without entering preferences',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      const storage = FlutterSecureStorage();
      Future<void> openVault() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SecureVaultCard(storage: storage)),
        ),
      );
      await openVault();
      await tester.pumpAndSettle();
      expect(find.text('No token saved'), findsOneWidget);
      await tester.tap(find.text('Save test token'));
      await tester.pumpAndSettle();
      expect(
        await storage.read(key: SecureVaultCard.tokenKey),
        'mock_course_token_11',
      );
      expect(find.text('mock_course_token_11'), findsNothing);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      await tester.pumpWidget(const SizedBox());
      await openVault();
      await tester.pumpAndSettle();
      expect(find.text('Token restored from secure storage'), findsOneWidget);
      await tester.tap(find.text('Delete token'));
      await tester.pumpAndSettle();
      expect(await storage.read(key: SecureVaultCard.tokenKey), isNull);
      expect(find.text('No token saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
