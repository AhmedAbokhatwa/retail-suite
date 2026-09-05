import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/auth_service.dart';
import '../../core/storage/secure_storage.dart';

final secureStorageProvider = Provider((ref) => SecureStorage());

final apiClientProvider = Provider((ref) => ApiClient(ref.watch(secureStorageProvider)));

final authServiceProvider = Provider(
  (ref) => AuthService(ref.watch(apiClientProvider), ref.watch(secureStorageProvider)),
);

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({this.status = AuthStatus.unknown, this.error});
  final AuthStatus status;
  final String? error;

  AuthState copyWith({AuthStatus? status, String? error}) =>
      AuthState(status: status ?? this.status, error: error);
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._authService) : super(const AuthState()) {
    _bootstrap();
  }

  final AuthService _authService;

  Future<void> _bootstrap() async {
    final loggedIn = await _authService.isLoggedIn;
    state = AuthState(status: loggedIn ? AuthStatus.authenticated : AuthStatus.unauthenticated);
  }

  Future<void> login(String usr, String pwd) async {
    final result = await _authService.login(usr: usr, pwd: pwd);
    state = AuthState(
      status: result.success ? AuthStatus.authenticated : AuthStatus.unauthenticated,
      error: result.message,
    );
  }

  Future<void> logout() async {
    await _authService.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref.watch(authServiceProvider)),
);
