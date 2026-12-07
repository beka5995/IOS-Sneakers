import 'dart:ui' show PointerDeviceKind;

// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/cart_bloc.dart';
import 'bloc/auth_cubit.dart';
import 'providers/auth_provider.dart';
import 'providers/vault_provider.dart';
import 'screens/store_screen.dart';
import 'screens/product_link_screen.dart';
import 'screens/account_screen.dart';
import 'services/product_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final initialDark = preferences.get(VaultProvider.themeKey) == true;
  final auth = AuthProvider();
  await auth.initialize();
  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: BlocProvider(
        create: (_) => AuthCubit(auth),
        child: SessionScope(preferences: preferences, initialDark: initialDark),
      ),
    ),
  );
}

/// Replace account-scoped stores without replacing the Navigator or login listener.
class SessionScope extends StatefulWidget {
  final SharedPreferences preferences;
  final bool? initialDark;
  const SessionScope({super.key, required this.preferences, this.initialDark});
  @override
  State<SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<SessionScope> {
  AuthProvider? _auth;
  CartBloc? _cart;
  VaultProvider? _vault;
  String? _id;
  late Widget _initialHome;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (_auth == null) {
      _auth = auth;
      _initialHome = auth.user == null
          ? const AccountScreen()
          : StoreScreen(cache: ProductCache(widget.preferences));
      auth.addListener(_sessionChanged);
      _replaceStores();
    }
  }

  void _replaceStores() {
    final oldCart = _cart;
    final oldVault = _vault;
    _id = _auth!.user?.id;
    _cart = CartBloc(preferences: widget.preferences, accountId: _id);
    _vault = VaultProvider(
      widget.preferences,
      accountId: _id,
      defaultName: _auth!.user?.name,
      initialDark: oldVault == null ? widget.initialDark : null,
    );
    // Existing routes see the new providers before old notifiers are disposed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldCart?.close();
      oldVault?.dispose();
    });
  }

  void _sessionChanged() {
    if (_id != _auth!.user?.id) setState(_replaceStores);
  }

  @override
  void dispose() {
    _auth?.removeListener(_sessionChanged);
    _cart?.close();
    _vault?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cart!,
    child: ChangeNotifierProvider.value(
      value: _vault!,
      child: SneakerApp(
        home: _initialHome,
        cache: ProductCache(widget.preferences),
      ),
    ),
  );
}

class SneakerApp extends StatelessWidget {
  final Widget? home;
  final ProductCache? cache;
  const SneakerApp({super.key, this.home, this.cache});
  Route<void>? routeFor(RouteSettings settings) {
    final uri = Uri.tryParse(settings.name ?? '');
    if (uri == null ||
        cache == null ||
        (uri.hasScheme && (uri.scheme != 'narxoz' || uri.host != 'store')) ||
        uri.pathSegments.length != 2 ||
        uri.pathSegments.first != 'product') {
      return null;
    }
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => ProductLinkScreen(
        id: int.tryParse(uri.pathSegments.last),
        cache: cache!,
      ),
    );
  }

  ThemeData _theme(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF386428),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF7F7F2)
          : colors.surface,
      inputDecorationTheme: InputDecorationTheme(
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = context.watch<VaultProvider>().darkMode;
    return MaterialApp(
      onGenerateRoute: routeFor,
      title: 'SneakShop',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.stylus,
          PointerDeviceKind.trackpad,
        },
      ),
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      home: home ?? const StoreScreen(),
    );
  }
}
