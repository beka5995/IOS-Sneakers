import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../providers/auth_provider.dart';

abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  final String username, email;
  const AuthSuccess(this.username, this.email);
  @override
  List<Object?> get props => [username, email];
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

class AuthCubit extends Cubit<AuthState> {
  final AuthProvider accounts;
  final Duration delay;
  AuthCubit(this.accounts, {this.delay = const Duration(milliseconds: 600)})
    : super(
        accounts.user == null
            ? const AuthInitial()
            : AuthSuccess(accounts.user!.name, accounts.user!.email),
      );
  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    await Future<void>.delayed(delay);
    if (isClosed) return;
    final success = await accounts.signIn(email, password);
    if (isClosed) return;
    if (success && accounts.user != null) {
      emit(AuthSuccess(accounts.user!.name, accounts.user!.email));
    } else {
      emit(AuthError(accounts.error ?? 'Unable to sign in.'));
    }
  }

  Future<void> logout() async {
    if (await accounts.signOut() && !isClosed) emit(const AuthInitial());
  }
}
