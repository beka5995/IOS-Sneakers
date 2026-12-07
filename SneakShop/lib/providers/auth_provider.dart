import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocalUser {
  final String id;
  final String name;
  final String email;
  const LocalUser({required this.id, required this.name, required this.email});
}

/// Device-local course accounts, not server authentication.
class AuthProvider extends ChangeNotifier {
  static const accountsKey = 'local_accounts_v1';
  static const sessionKey = 'local_account_session_v1';
  final FlutterSecureStorage _storage;
  final Pbkdf2 _kdf;
  Map<String, dynamic> _accounts = {};
  LocalUser? user;
  bool ready = false;
  bool busy = false;
  String? error;

  AuthProvider({this._storage = const FlutterSecureStorage(), Pbkdf2? kdf})
    : _kdf =
          kdf ??
          Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 210000, bits: 256);

  Future<void> initialize() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final raw = await _storage.read(key: accountsKey);
      final decoded = raw == null ? <String, dynamic>{} : jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid accounts');
      }
      for (final entry in decoded.entries) {
        final record = entry.value;
        if (record is! Map<String, dynamic> ||
            record['id'] is! String ||
            record['name'] is! String ||
            record['salt'] is! String ||
            record['hash'] is! String) {
          throw const FormatException('Invalid account record');
        }
      }
      _accounts = decoded;
      final email = await _storage.read(key: sessionKey);
      user = email == null || !_accounts.containsKey(email)
          ? null
          : _user(email);
      ready = true;
    } catch (_) {
      ready = false;
      error = 'Account storage could not be opened. Retry on this device.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  LocalUser _user(String email) {
    final record = _accounts[email] as Map<String, dynamic>;
    return LocalUser(
      id: record['id'] as String,
      name: record['name'] as String,
      email: email,
    );
  }

  Future<String> _hash(String password, String salt) async {
    final key = await _kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: base64Url.decode(salt),
    );
    return base64Url.encode(await key.extractBytes());
  }

  bool _equals(String a, String b) {
    final left = utf8.encode(a);
    final right = utf8.encode(b);
    if (left.length != right.length) return false;
    var difference = 0;
    for (var i = 0; i < left.length; i++) {
      difference |= left[i] ^ right[i];
    }
    return difference == 0;
  }

  Future<bool> _action(Future<void> Function() action) async {
    if (busy) return false;
    if (!ready) {
      error = 'Account storage is not ready. Open Account and retry.';
      notifyListeners();
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FormatException catch (failure) {
      error = failure.message;
      return false;
    } catch (_) {
      error = 'Could not save account changes. Please try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> register(
    String name,
    String email,
    String password,
  ) => _action(() async {
    email = email.trim().toLowerCase();
    name = name.trim();
    if (name.isEmpty || name.length > 60) {
      throw const FormatException('Enter a name of 1–60 characters.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      throw const FormatException('Enter a valid email.');
    }
    if (password.length < 8) {
      throw const FormatException('Password must have at least 8 characters.');
    }
    if (_accounts.containsKey(email)) {
      throw const FormatException(
        'This email already has an account on this device.',
      );
    }
    final random = Random.secure();
    final salt = base64Url.encode(
      List.generate(16, (_) => random.nextInt(256)),
    );
    final id = base64Url.encode(List.generate(18, (_) => random.nextInt(256)));
    final next = Map<String, dynamic>.of(_accounts);
    next[email] = {
      'id': id,
      'name': name,
      'salt': salt,
      'hash': await _hash(password, salt),
    };
    await _storage.write(key: accountsKey, value: jsonEncode(next));
    _accounts = next;
    // Registration creates an account; sign-in is a separate explicit step.
  });

  Future<bool> signIn(String email, String password) => _action(() async {
    email = email.trim().toLowerCase();
    final record = _accounts[email];
    if (record is! Map<String, dynamic> ||
        !_equals(
          await _hash(password, record['salt'] as String),
          record['hash'] as String,
        )) {
      throw const FormatException('Email or password is incorrect.');
    }
    await _storage.write(key: sessionKey, value: email);
    user = _user(email);
  });

  Future<bool> signOut() => _action(() async {
    await _storage.delete(key: sessionKey);
    user = null;
  });

  Future<bool> rename(String name) => _action(() async {
    final current = user;
    if (current == null) throw const FormatException('Sign in first.');
    name = name.trim();
    if (name.isEmpty || name.length > 60) {
      throw const FormatException('Enter a name of 1–60 characters.');
    }
    final next = Map<String, dynamic>.of(_accounts);
    next[current.email] = {
      ...(_accounts[current.email] as Map<String, dynamic>),
      'name': name,
    };
    await _storage.write(key: accountsKey, value: jsonEncode(next));
    _accounts = next;
    user = _user(current.email);
  });
}
