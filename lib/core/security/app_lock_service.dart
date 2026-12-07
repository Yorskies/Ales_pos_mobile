import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class AppLockAuthResult {
  const AppLockAuthResult({
    required this.authenticated,
    this.errorMessage,
  });

  final bool authenticated;
  final String? errorMessage;
}

class AppLockService {
  AppLockService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<bool> isSupported() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (supported) return true;
      return await _localAuth.canCheckBiometrics;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<AppLockAuthResult> authenticate({required String reason}) async {
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok) {
        return const AppLockAuthResult(authenticated: true);
      }
      return const AppLockAuthResult(
        authenticated: false,
        errorMessage: 'Autentikasi dibatalkan atau gagal.',
      );
    } on LocalAuthException catch (e) {
      return AppLockAuthResult(
        authenticated: false,
        errorMessage: _mapLocalAuthError(e),
      );
    } on MissingPluginException {
      return const AppLockAuthResult(
        authenticated: false,
        errorMessage: 'Kunci biometrik tidak tersedia di perangkat ini.',
      );
    } on PlatformException catch (e) {
      return AppLockAuthResult(
        authenticated: false,
        errorMessage: e.message ?? 'Gagal memverifikasi biometrik perangkat.',
      );
    } catch (_) {
      return const AppLockAuthResult(
        authenticated: false,
        errorMessage: 'Gagal memverifikasi biometrik perangkat.',
      );
    }
  }

  String _mapLocalAuthError(LocalAuthException e) {
    return switch (e.code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled =>
        'Verifikasi dibatalkan.',
      LocalAuthExceptionCode.noBiometricsEnrolled ||
      LocalAuthExceptionCode.noCredentialsSet =>
        'Belum ada sidik jari, wajah, atau PIN layar yang aktif di perangkat ini.',
      LocalAuthExceptionCode.temporaryLockout =>
        'Terlalu banyak percobaan gagal. Coba lagi beberapa saat.',
      LocalAuthExceptionCode.biometricLockout =>
        'Biometrik terkunci sementara. Gunakan PIN/pola perangkat.',
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
        'Sensor biometrik tidak tersedia di perangkat ini.',
      _ => e.description ?? 'Gagal memverifikasi biometrik perangkat.',
    };
  }
}
