import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

// État de l'authentification
class AuthState {
  final User? user;
  final bool isLoggedIn;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.user,
    this.isLoggedIn = false,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    User? user,
    bool? isLoggedIn,
    bool? isLoading,
    String? error,
  }) =>
      AuthState(
        user: user ?? this.user,
        isLoggedIn: isLoggedIn ?? this.isLoggedIn,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _service;

  AuthNotifier(this._service) : super(const AuthState()) {
    _checkLoginStatus();
  }

  // Vérifie au démarrage si un token existe déjà
  Future<void> _checkLoginStatus() async {
    state = state.copyWith(isLoading: true);
    try {
      final loggedIn = await _service.isLoggedIn();
      if (loggedIn) {
        final user = await _service.getProfil();
        state = state.copyWith(isLoggedIn: true, user: user, isLoading: false);
      } else {
        state = state.copyWith(isLoggedIn: false, isLoading: false);
      }
    } catch (_) {
      state = state.copyWith(isLoggedIn: false, isLoading: false);
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _service.login(email, password);
      state = state.copyWith(isLoggedIn: true, user: user, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> logout() async {
    await _service.logout();
    state = const AuthState();
  }

  void clearError() => state = state.copyWith(error: null);
}

// Providers
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authServiceProvider));
});

// Raccourci pour accéder à l'utilisateur courant
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authProvider).user;
});
