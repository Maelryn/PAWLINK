import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_config.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import 'data/auth_models.dart';
import 'data/auth_repository.dart';
import '../../core/i18n/app_strings.dart';

/// Null in demo mode: the account screen then explains that sign-in needs the API.
final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  if (!ApiConfig.on(ApiFeature.auth)) return null;
  return ApiAuthRepository(ref.watch(apiClientProvider), ref.watch(appStringsProvider));
});

class AuthState {
  const AuthState({this.user, this.busy = false, this.error});

  final AuthUser? user;
  final bool busy;
  final String? error;

  bool get signedIn => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool? busy,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) => AuthState(
    user: clearUser ? null : user ?? this.user,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
  );
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repository = ref.watch(authRepositoryProvider);
    if (repository != null) {
      // A stored refresh cookie turns into a session without the user typing
      // anything; a 401 simply means "not signed in".
      Future.microtask(() async {
        try {
          final user = await repository.restore();
          if (user != null && ref.mounted) state = AuthState(user: user);
        } on ApiException {
          // Offline or expired: stay signed out.
        }
      });
    }
    return const AuthState();
  }

  Future<bool> login({required String email, required String password}) async {
    final repository = ref.read(authRepositoryProvider);
    if (repository == null) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final user = await repository.login(email: email, password: password);
      state = AuthState(user: user);
      return true;
    } on ApiException catch (error) {
      state = state.copyWith(busy: false, error: error.localized(ref.read(appStringsProvider)));
      return false;
    }
  }

  /// Returns the code sent (local console mode) so the screen can show it.
  Future<OtpSent?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    if (repository == null) return null;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final sent = await repository.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );
      state = state.copyWith(busy: false);
      return sent;
    } on ApiException catch (error) {
      state = state.copyWith(busy: false, error: error.localized(ref.read(appStringsProvider)));
      return null;
    }
  }

  Future<bool> verifyPhone({
    required String phone,
    required String code,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    if (repository == null) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final user = await repository.verifyPhone(phone: phone, code: code);
      state = AuthState(user: user);
      return true;
    } on ApiException catch (error) {
      state = state.copyWith(busy: false, error: error.localized(ref.read(appStringsProvider)));
      return false;
    }
  }

  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    state = const AuthState(busy: true);
    await repository?.logout();
    state = const AuthState();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
