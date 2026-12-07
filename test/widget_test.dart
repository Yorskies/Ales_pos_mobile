import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/app.dart';
import 'package:mobile_pos/core/storage/secure_storage_service.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

class _InMemoryStorage extends SecureStorageService {
  String? _token;
  String? _baseUrl;
  String? _themeMode;
  bool _biometricEnabled = false;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<void> deleteToken() async => _token = null;

  @override
  Future<String?> readBaseUrl() async => _baseUrl;

  @override
  Future<void> saveBaseUrl(String baseUrl) async => _baseUrl = baseUrl;

  @override
  Future<String?> readThemeMode() async => _themeMode;

  @override
  Future<void> saveThemeMode(String mode) async => _themeMode = mode;

  @override
  Future<bool> readBiometricEnabled() async => _biometricEnabled;

  @override
  Future<void> saveBiometricEnabled(bool enabled) async =>
      _biometricEnabled = enabled;
}

void main() {
  testWidgets('menampilkan LoginScreen gaya ATLAS saat belum ada sesi tersimpan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(_InMemoryStorage()),
        ],
        child: const PosMonitorApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('POS_ALES'), findsOneWidget);
    expect(find.text('MONITOR'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(find.text('monitor.astpos.online'), findsOneWidget);

    await tester.tap(find.text('Ubah Server'));
    await tester.pumpAndSettle();
    expect(find.text('ALAMAT SERVER VPS'), findsOneWidget);
  });
}
