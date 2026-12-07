import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/storage/secure_storage_service.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';
import 'package:mobile_pos/features/auth/auth_repository.dart';

final secureStorageProvider = Provider<SecureStorageService>(
  (ref) => SecureStorageService(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(baseUrl: AppConfig.initialBaseUrl),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
  offlineRetry,
}

class AuthState {
  const AuthState({
    required this.status,
    required this.baseUrl,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final AuthStatus status;
  final String baseUrl;
  final UserProfile? user;
  final bool isSubmitting;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    String? baseUrl,
    UserProfile? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      baseUrl: baseUrl ?? this.baseUrl,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  bool _bootstrapped = false;

  @override
  AuthState build() {
    final client = ref.read(apiClientProvider);
    client.onUnauthorized = handleUnauthorized;

    if (!_bootstrapped) {
      _bootstrapped = true;
      Future.microtask(restoreSession);
    }

    return AuthState(
      status: AuthStatus.initializing,
      baseUrl: AppConfig.initialBaseUrl,
    );
  }

  Future<void> restoreSession() async {
    final storage = ref.read(secureStorageProvider);
    final client = ref.read(apiClientProvider);
    final repository = ref.read(authRepositoryProvider);

    final storedUrl = await storage.readBaseUrl();
    final effectiveUrl =
        (storedUrl != null && storedUrl.isNotEmpty) ? storedUrl : AppConfig.initialBaseUrl;
    client.setBaseUrl(effectiveUrl);

    final token = await storage.readToken();
    if (token == null || token.isEmpty || effectiveUrl.isEmpty) {
      client.setToken(null);
      state = AuthState(
        status: AuthStatus.unauthenticated,
        baseUrl: effectiveUrl,
      );
      return;
    }

    client.setToken(token);
    state = state.copyWith(
      status: AuthStatus.initializing,
      baseUrl: effectiveUrl,
      clearError: true,
    );

    try {
      final user = await repository.fetchMe();
      state = AuthState(
        status: AuthStatus.authenticated,
        baseUrl: effectiveUrl,
        user: user,
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        state = AuthState(
          status: AuthStatus.offlineRetry,
          baseUrl: effectiveUrl,
          errorMessage: e.message,
        );
        return;
      }

      await storage.deleteToken();
      client.setToken(null);
      state = AuthState(
        status: AuthStatus.unauthenticated,
        baseUrl: effectiveUrl,
        errorMessage: e.message,
      );
    }
  }

  Future<void> login({
    required String rawBaseUrl,
    required String username,
    required String password,
  }) async {
    final normalizedUrl = AppConfig.normalizeBaseUrl(rawBaseUrl);
    if (normalizedUrl == null) {
      state = state.copyWith(
        errorMessage: 'Alamat server VPS tidak valid. Contoh: https://pos.domain.com',
      );
      return;
    }

    final storage = ref.read(secureStorageProvider);
    final client = ref.read(apiClientProvider);
    final repository = ref.read(authRepositoryProvider);

    state = state.copyWith(
      isSubmitting: true,
      baseUrl: normalizedUrl,
      clearError: true,
    );

    client.setBaseUrl(normalizedUrl);
    client.setToken(null);
    await storage.saveBaseUrl(normalizedUrl);

    try {
      final result = await repository.login(
        username: username,
        password: password,
      );

      client.setToken(result.token);
      await storage.saveToken(result.token);

      state = AuthState(
        status: AuthStatus.authenticated,
        baseUrl: normalizedUrl,
        user: result.user,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: e.message,
      );
    }
  }

  Future<void> logout() async {
    final storage = ref.read(secureStorageProvider);
    final client = ref.read(apiClientProvider);
    final repository = ref.read(authRepositoryProvider);

    state = state.copyWith(isSubmitting: true, clearError: true);
    await repository.logout();
    await storage.deleteToken();
    client.setToken(null);

    state = AuthState(
      status: AuthStatus.unauthenticated,
      baseUrl: state.baseUrl,
    );
  }

  Future<String?> updateBaseUrl(String rawBaseUrl) async {
    final normalizedUrl = AppConfig.normalizeBaseUrl(rawBaseUrl);
    if (normalizedUrl == null) {
      return 'Alamat server VPS tidak valid.';
    }

    final storage = ref.read(secureStorageProvider);
    final client = ref.read(apiClientProvider);
    final repository = ref.read(authRepositoryProvider);

    final changed = normalizedUrl != state.baseUrl;
    if (changed && state.status == AuthStatus.authenticated) {
      await repository.logout();
      await storage.deleteToken();
      client.setToken(null);
    }

    await storage.saveBaseUrl(normalizedUrl);
    client.setBaseUrl(normalizedUrl);

    if (changed && state.status == AuthStatus.authenticated) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        baseUrl: normalizedUrl,
        errorMessage: 'Alamat server diubah. Silakan login kembali.',
      );
    } else {
      state = state.copyWith(baseUrl: normalizedUrl, clearError: true);
    }

    return null;
  }

  Future<void> handleUnauthorized() async {
    if (state.status == AuthStatus.unauthenticated) return;
    final storage = ref.read(secureStorageProvider);
    final client = ref.read(apiClientProvider);
    await storage.deleteToken();
    client.setToken(null);
    state = AuthState(
      status: AuthStatus.unauthenticated,
      baseUrl: state.baseUrl,
      errorMessage: 'Sesi berakhir. Silakan login kembali.',
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
