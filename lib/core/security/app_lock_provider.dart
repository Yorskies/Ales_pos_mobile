import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/security/app_lock_service.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

final appLockServiceProvider = Provider<AppLockService>(
  (ref) => AppLockService(),
);

class AppLockState {
  const AppLockState({
    this.initialized = false,
    this.enabled = false,
    this.supported = false,
    this.isLocked = false,
    this.isAuthenticating = false,
    this.errorMessage,
  });

  final bool initialized;
  final bool enabled;
  final bool supported;
  final bool isLocked;
  final bool isAuthenticating;
  final String? errorMessage;

  AppLockState copyWith({
    bool? initialized,
    bool? enabled,
    bool? supported,
    bool? isLocked,
    bool? isAuthenticating,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppLockState(
      initialized: initialized ?? this.initialized,
      enabled: enabled ?? this.enabled,
      supported: supported ?? this.supported,
      isLocked: isLocked ?? this.isLocked,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AppLockNotifier extends Notifier<AppLockState> {
  @override
  AppLockState build() {
    Future.microtask(initialize);
    return const AppLockState();
  }

  Future<void> initialize() async {
    final storage = ref.read(secureStorageProvider);
    final service = ref.read(appLockServiceProvider);
    final enabled = await storage.readBiometricEnabled();
    final supported = await service.isSupported();
    // Jika perangkat tidak lagi mendukung biometrik/kunci layar, jangan kunci mati pengguna.
    final effectiveEnabled = enabled && supported;
    state = state.copyWith(
      initialized: true,
      enabled: effectiveEnabled,
      supported: supported,
      isLocked: effectiveEnabled,
      clearError: true,
    );
  }

  Future<String?> setEnabled(bool nextEnabled) async {
    if (state.isAuthenticating) return null;

    final service = ref.read(appLockServiceProvider);
    final storage = ref.read(secureStorageProvider);

    if (nextEnabled) {
      final supported = await service.isSupported();
      if (!supported) {
        state = state.copyWith(supported: false);
        return 'Perangkat ini tidak mendukung kunci biometrik atau PIN layar.';
      }
    }

    state = state.copyWith(isAuthenticating: true, clearError: true);
    final result = await service.authenticate(
      reason: nextEnabled
          ? 'Konfirmasi identitas untuk mengaktifkan kunci biometrik'
          : 'Konfirmasi identitas untuk menonaktifkan kunci biometrik',
    );
    state = state.copyWith(isAuthenticating: false);

    if (!result.authenticated) {
      return result.errorMessage ?? 'Autentikasi biometrik gagal.';
    }

    await storage.saveBiometricEnabled(nextEnabled);
    state = state.copyWith(
      enabled: nextEnabled,
      supported: true,
      isLocked: false,
      clearError: true,
    );
    return null;
  }

  Future<bool> unlock() async {
    if (!state.isLocked || state.isAuthenticating) return !state.isLocked;

    state = state.copyWith(isAuthenticating: true, clearError: true);
    final result = await ref.read(appLockServiceProvider).authenticate(
          reason: 'Buka kunci POS_ALES Monitor',
        );

    if (result.authenticated) {
      state = state.copyWith(
        isLocked: false,
        isAuthenticating: false,
        clearError: true,
      );
      return true;
    }

    state = state.copyWith(
      isLocked: true,
      isAuthenticating: false,
      errorMessage: result.errorMessage,
    );
    return false;
  }

  void onAppPaused() {
    if (state.enabled && !state.isAuthenticating && !state.isLocked) {
      state = state.copyWith(isLocked: true, clearError: true);
    }
  }

  void markUnlockedAfterLogin() {
    if (state.isLocked) {
      state = state.copyWith(isLocked: false, clearError: true);
    }
  }

  void clearLockState() {
    state = state.copyWith(
      isLocked: false,
      isAuthenticating: false,
      clearError: true,
    );
  }
}

final appLockProvider = NotifierProvider<AppLockNotifier, AppLockState>(
  AppLockNotifier.new,
);
