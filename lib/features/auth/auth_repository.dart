import 'package:dio/dio.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';

class LoginResult {
  const LoginResult({required this.user, required this.token});

  final UserProfile user;
  final String token;
}

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<LoginResult> login({
    required String username,
    required String password,
  }) async {
    final response = await _client.postJson(
      '/login',
      data: {
        'username': username.trim(),
        'password': password,
      },
    );

    final data = response['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Data login tidak lengkap dari server.');
    }

    final map = Map<String, dynamic>.from(data);
    final rawUser = map['user'];
    final token = map['token']?.toString() ?? '';

    if (rawUser is! Map || token.isEmpty) {
      throw const ApiException(message: 'Token atau profil user tidak ditemukan.');
    }

    final user = UserProfile.fromJson(Map<String, dynamic>.from(rawUser));
    if (!user.isAdmin) {
      await _revokeTokenQuietly(token);
      throw const ApiException(
        message: 'Aplikasi monitoring hanya untuk akun Admin/Owner.',
        statusCode: 403,
      );
    }

    return LoginResult(user: user, token: token);
  }

  Future<UserProfile> fetchMe() async {
    final response = await _client.getJson('/me');
    final data = response['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Gagal membaca profil user aktif.');
    }

    final user = UserProfile.fromJson(Map<String, dynamic>.from(data));
    if (!user.isAdmin) {
      throw const ApiException(
        message: 'Akun ini bukan Admin/Owner.',
        statusCode: 403,
      );
    }
    return user;
  }

  Future<void> logout() async {
    try {
      await _client.postJson('/logout');
    } on ApiException {
      // Tetap lanjut bersihkan sesi lokal walau server tidak terjangkau atau token sudah kedaluwarsa.
    }
  }

  Future<StoreProfile> fetchStoreProfile() async {
    final response = await _client.getJson('/settings/store');
    final data = response['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Gagal memuat profil toko.');
    }
    return StoreProfile.fromJson(Map<String, dynamic>.from(data));
  }

  Future<SyncStatus> fetchSyncStatus() async {
    final response = await _client.getJson('/sync/status');
    final data = response['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Gagal memuat status sinkronisasi.');
    }
    return SyncStatus.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> _revokeTokenQuietly(String token) async {
    try {
      await _client.postJson(
        '/logout',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on ApiException {
      // Abaikan kegagalan revoke token non-admin.
    }
  }
}
