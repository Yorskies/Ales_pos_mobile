import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _keyToken = 'auth_token';
  static const _keyBaseUrl = 'api_base_url';
  static const _keyThemeMode = 'theme_mode';
  static const _keyBiometricEnabled = 'biometric_lock_enabled';

  Future<String?> readToken() => _storage.read(key: _keyToken);

  Future<void> saveToken(String token) =>
      _storage.write(key: _keyToken, value: token);

  Future<void> deleteToken() => _storage.delete(key: _keyToken);

  Future<String?> readBaseUrl() => _storage.read(key: _keyBaseUrl);

  Future<void> saveBaseUrl(String baseUrl) =>
      _storage.write(key: _keyBaseUrl, value: baseUrl);

  Future<String?> readThemeMode() => _storage.read(key: _keyThemeMode);

  Future<void> saveThemeMode(String mode) =>
      _storage.write(key: _keyThemeMode, value: mode);

  Future<bool> readBiometricEnabled() async =>
      (await _storage.read(key: _keyBiometricEnabled)) == '1';

  Future<void> saveBiometricEnabled(bool enabled) =>
      _storage.write(key: _keyBiometricEnabled, value: enabled ? '1' : '0');
}
