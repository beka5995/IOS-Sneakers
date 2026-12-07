import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sneaker_app/providers/auth_provider.dart';
import 'package:sneaker_app/bloc/cart_bloc.dart';
import 'package:sneaker_app/providers/vault_provider.dart';
import 'package:sneaker_app/data/products.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  AuthProvider account() => AuthProvider(
    kdf: Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 1000, bits: 256),
  );
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'register, duplicate email, wrong password, restart and logout',
    () async {
      final first = account();
      await first.initialize();
      expect(first.ready, true);
      expect(
        await first.register('Damir', '  DAMIR@example.com ', 'password123'),
        true,
      );
      expect(first.user, isNull);
      expect(
        await first.register('Other', 'damir@example.com', 'password123'),
        false,
      );
      expect(first.error, contains('already'));
      expect(await first.signIn('damir@example.com', 'incorrect'), false);
      expect(await first.signIn('Damir@example.com', 'password123'), true);
      expect(first.user!.name, 'Damir');
      final id = first.user!.id;
      expect(await first.rename('Updated Name'), true);
      first.dispose();
      final restored = account();
      await restored.initialize();
      expect(restored.user!.id, id);
      expect(restored.user!.name, 'Updated Name');
      expect(await restored.signOut(), true);
      restored.dispose();
      final signedOut = account();
      await signedOut.initialize();
      expect(signedOut.user, isNull);
      signedOut.dispose();
    },
  );

  test(
    'passwords are salted hashes in secure storage, not preferences',
    () async {
      final auth = account();
      await auth.initialize();
      expect(
        await auth.register('One', 'one@example.com', 'samepassword'),
        true,
      );
      expect(
        await auth.register('Two', 'two@example.com', 'samepassword'),
        true,
      );
      const secure = FlutterSecureStorage();
      final raw = (await secure.read(key: AuthProvider.accountsKey))!;
      expect(raw, isNot(contains('samepassword')));
      final records = jsonDecode(raw) as Map;
      expect(
        records['one@example.com']['hash'],
        isNot(records['two@example.com']['hash']),
      );
      expect(
        records['one@example.com']['salt'],
        isNot(records['two@example.com']['salt']),
      );
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      auth.dispose();
    },
  );

  test(
    'corrupt account records do not get overwritten by registration',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        AuthProvider.accountsKey: '{broken',
      });
      final auth = account();
      await auth.initialize();
      expect(auth.ready, false);
      expect(
        await auth.register('One', 'one@example.com', 'password123'),
        false,
      );
      expect(
        await const FlutterSecureStorage().read(key: AuthProvider.accountsKey),
        '{broken',
      );
      auth.dispose();
    },
  );

  test('cart and notes are separated between guest and accounts', () async {
    final prefs = await SharedPreferences.getInstance();
    final guest = CartBloc(preferences: prefs);
    guest.add(AddProductEvent(sneakerProducts[0]));
    await guest.settled;
    final first = CartBloc(preferences: prefs, accountId: 'one');
    expect(first.state.items, isEmpty);
    first.add(AddProductEvent(sneakerProducts[1]));
    await first.settled;
    final second = CartBloc(preferences: prefs, accountId: 'two');
    expect(second.state.items, isEmpty);
    final again = CartBloc(preferences: prefs, accountId: 'one');
    expect(again.state.items.single.product.id, sneakerProducts[1].id);
    final notes = VaultProvider(prefs, accountId: 'one');
    await notes.addNote('Private task');
    final otherNotes = VaultProvider(prefs, accountId: 'two');
    expect(otherNotes.notes, isEmpty);
    for (final cart in [guest, first, second, again]) {
      cart.close();
    }
    notes.dispose();
    otherNotes.dispose();
  });
}
