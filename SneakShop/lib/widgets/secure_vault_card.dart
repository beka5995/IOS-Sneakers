// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureVaultCard extends StatefulWidget {
  final FlutterSecureStorage storage;
  const SecureVaultCard({
    super.key,
    this.storage = const FlutterSecureStorage(),
  });

  static const tokenKey = 'course_mock_api_token';

  @override
  State<SecureVaultCard> createState() => _SecureVaultCardState();
}

class _SecureVaultCardState extends State<SecureVaultCard> {
  bool _busy = false;
  String _status = 'Checking saved token…';

  @override
  void initState() {
    super.initState();
    _perform('read');
  }

  Future<void> _perform(String action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (action == 'save') {
        await widget.storage.write(
          key: SecureVaultCard.tokenKey,
          value: 'mock_course_token_11',
        );
      } else if (action == 'delete') {
        await widget.storage.delete(key: SecureVaultCard.tokenKey);
      }
      // Read back to verify the operation. Never log or display the token.
      final token = await widget.storage.read(key: SecureVaultCard.tokenKey);
      if (!mounted) return;
      setState(
        () => _status = token == null
            ? 'No token saved'
            : 'Token restored from secure storage',
      );
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _status =
            'Secure storage is unavailable. Try again on your device.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Secure Vault', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Save a mock API token for the storage exercise.'),
          const SizedBox(height: 8),
          Text(
            _busy ? 'Working…' : _status,
            key: const ValueKey('secureVaultStatus'),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _busy ? null : () => _perform('save'),
                child: const Text('Save test token'),
              ),
              TextButton(
                onPressed: _busy ? null : () => _perform('read'),
                child: const Text('Read token'),
              ),
              TextButton(
                onPressed: _busy ? null : () => _perform('delete'),
                child: const Text('Delete token'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
