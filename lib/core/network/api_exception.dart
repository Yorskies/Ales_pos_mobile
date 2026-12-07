import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isRateLimited => statusCode == 429;

  factory ApiException.fromDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const ApiException(
        message:
            'Tidak dapat terhubung ke server. Periksa koneksi internet atau alamat VPS.',
        isNetworkError: true,
      );
    }

    final statusCode = e.response?.statusCode;
    final data = e.response?.data;

    if (statusCode == 401) {
      return const ApiException(
        message: 'Sesi berakhir. Silakan login kembali.',
        statusCode: 401,
      );
    }

    if (statusCode == 429) {
      return const ApiException(
        message: 'Terlalu banyak percobaan login, tunggu beberapa saat.',
        statusCode: 429,
      );
    }

    if (statusCode == 422 && data is Map<String, dynamic>) {
      final validationMessage = _extractValidationErrors(data['errors']);
      if (validationMessage != null) {
        return ApiException(message: validationMessage, statusCode: 422);
      }
    }

    if (data is Map<String, dynamic>) {
      final serverMessage = data['message']?.toString().trim();
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return ApiException(message: serverMessage, statusCode: statusCode);
      }
    }

    if (statusCode == 403) {
      return const ApiException(
        message: 'Akses ditolak. Fitur ini hanya untuk Admin.',
        statusCode: 403,
      );
    }

    return ApiException(
      message: statusCode != null
          ? 'Terjadi kesalahan pada server (HTTP $statusCode).'
          : 'Permintaan gagal diproses. Coba lagi.',
      statusCode: statusCode,
      isNetworkError: statusCode == null,
    );
  }

  /// AuthService mengirim key validasi seperti `Usern`/`Passw`, bukan hanya `username`/`password`.
  static String? _extractValidationErrors(dynamic errors) {
    if (errors is! Map) return null;
    final messages = <String>[];
    for (final value in errors.values) {
      if (value is List) {
        for (final item in value) {
          final text = item?.toString().trim();
          if (text != null && text.isNotEmpty) messages.add(text);
        }
      } else if (value != null) {
        final text = value.toString().trim();
        if (text.isNotEmpty) messages.add(text);
      }
    }
    return messages.isEmpty ? null : messages.join('\n');
  }

  @override
  String toString() => message;
}
