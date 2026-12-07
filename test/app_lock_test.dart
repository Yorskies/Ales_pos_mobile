import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/security/app_lock_provider.dart';
import 'package:mobile_pos/core/security/app_lock_service.dart';
import 'package:mobile_pos/core/storage/secure_storage_service.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

class _FakeStorage extends SecureStorageService {
  _FakeStorage({this.biometricEnabled = false});

  bool biometricEnabled;

  @override
  Future<bool> readBiometricEnabled() async => biometricEnabled;

  @override
  Future<void> saveBiometricEnabled(bool enabled) async =>
      biometricEnabled = enabled;
}

class _FakeLockService extends AppLockService {
  _FakeLockService({
    this.deviceSupported = true,
    this.nextResult = const AppLockAuthResult(authenticated: true),
  });

  bool deviceSupported;
  AppLockAuthResult nextResult;
  int authCalls = 0;

  @override
  Future<bool> isSupported() async => deviceSupported;

  @override
  Future<AppLockAuthResult> authenticate({required String reason}) async {
    authCalls++;
    return nextResult;
  }
}

void main() {
  group('AppLockNotifier', () {
    test('mengunci saat cold start bila biometrik aktif dan perangkat mendukung', () async {
      final storage = _FakeStorage(biometricEnabled: true);
      final service = _FakeLockService(deviceSupported: true);
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          appLockServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      await container.read(appLockProvider.notifier).initialize();
      final state = container.read(appLockProvider);

      expect(state.initialized, isTrue);
      expect(state.enabled, isTrue);
      expect(state.isLocked, isTrue);

      final unlocked = await container.read(appLockProvider.notifier).unlock();
      expect(unlocked, isTrue);
      expect(container.read(appLockProvider).isLocked, isFalse);
      expect(service.authCalls, 1);
    });

    test('tidak mengunci mati pengguna bila perangkat tidak mendukung biometrik', () async {
      final storage = _FakeStorage(biometricEnabled: true);
      final service = _FakeLockService(deviceSupported: false);
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          appLockServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      await container.read(appLockProvider.notifier).initialize();
      final state = container.read(appLockProvider);

      expect(state.supported, isFalse);
      expect(state.enabled, isFalse);
      expect(state.isLocked, isFalse);
    });

    test('toggle aktif/nonaktif butuh verifikasi, dan onAppPaused mengunci ulang', () async {
      final storage = _FakeStorage(biometricEnabled: false);
      final service = _FakeLockService(
        deviceSupported: true,
        nextResult: const AppLockAuthResult(
          authenticated: false,
          errorMessage: 'Verifikasi dibatalkan.',
        ),
      );
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          appLockServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(appLockProvider.notifier);
      await notifier.initialize();

      // Gagal saat verifikasi dibatalkan
      final err = await notifier.setEnabled(true);
      expect(err, 'Verifikasi dibatalkan.');
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(storage.biometricEnabled, isFalse);

      // Berhasil saat verifikasi sukses
      service.nextResult = const AppLockAuthResult(authenticated: true);
      final okErr = await notifier.setEnabled(true);
      expect(okErr, isNull);
      expect(container.read(appLockProvider).enabled, isTrue);
      expect(storage.biometricEnabled, isTrue);

      // Pause aplikasi mengunci ulang
      notifier.onAppPaused();
      expect(container.read(appLockProvider).isLocked, isTrue);

      // Login baru langsung membuka kunci
      notifier.markUnlockedAfterLogin();
      expect(container.read(appLockProvider).isLocked, isFalse);
    });
  });
}
