// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_cubit.dart';
import 'store_screen.dart';
import '../services/product_cache.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../providers/auth_provider.dart';
import 'registration_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  String? _loadedUserId;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthCubit>().login(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user != null && user.id != _loadedUserId) {
      _loadedUserId = user.id;
      _name.text = user.name;
    }
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) async {
        if (state is AuthError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is AuthSuccess) {
          final prefs = await SharedPreferences.getInstance();
          if (!context.mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (_) => StoreScreen(cache: ProductCache(prefs)),
            ),
            (_) => false,
          );
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(user == null ? 'Sign in' : 'My Account')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Icon(Icons.account_circle_outlined, size: 64),
                  const SizedBox(height: 16),
                  const Text(
                    'Accounts are saved on this device. They do not sync with other phones.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (!auth.ready) ...[
                    Text(auth.error ?? 'Opening account storage…'),
                    FilledButton(
                      onPressed: auth.busy ? null : auth.initialize,
                      child: const Text('Retry account storage'),
                    ),
                  ] else if (user == null)
                    Form(
                      key: _form,
                      child: Column(
                        children: [
                          TextFormField(
                            key: const ValueKey('loginEmail'),
                            controller: _email,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter your email.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const ValueKey('loginPassword'),
                            controller: _password,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                            ),
                            obscureText: true,
                            enableSuggestions: false,
                            autocorrect: false,
                            onFieldSubmitted: (_) {
                              if (!auth.busy && state is! AuthLoading) {
                                _signIn();
                              }
                            },
                            validator: (value) => value == null || value.isEmpty
                                ? 'Enter your password.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          if (state is AuthLoading)
                            const CircularProgressIndicator()
                          else
                            FilledButton(
                              onPressed: _signIn,
                              child: const Text('Sign in'),
                            ),
                          TextButton(
                            onPressed: auth.busy
                                ? null
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const RegistrationScreen(),
                                    ),
                                  ),
                            child: const Text('Create account'),
                          ),
                          TextButton(
                            onPressed: () async {
                              final prefs =
                                  await SharedPreferences.getInstance();
                              if (!context.mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      StoreScreen(cache: ProductCache(prefs)),
                                ),
                              );
                            },
                            child: const Text('Browse as guest'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Text(
                      'Hello, ${user.name}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(user.email),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _name,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Profile name',
                      ),
                    ),
                    FilledButton(
                      onPressed: auth.busy
                          ? null
                          : () async {
                              final saved = await auth.rename(_name.text);
                              if (!context.mounted || !saved) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Profile saved')),
                              );
                            },
                      child: const Text('Save profile'),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: auth.busy
                          ? null
                          : context.read<AuthCubit>().logout,
                      child: const Text('Sign out'),
                    ),
                  ],
                  if (auth.ready && auth.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        auth.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
