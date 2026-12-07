import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_pos/core/network/api_exception.dart';

class ApiClient {
  ApiClient({
    this._baseUrl = '',
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.baseUrl.isEmpty) {
            options.baseUrl = _baseUrl;
          }
          if (_token != null &&
              _token!.isNotEmpty &&
              !options.headers.containsKey('Authorization')) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          if (kDebugMode) {
            debugPrint('[API] -> ${options.method} ${options.uri}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            debugPrint(
              '[API] <- ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}',
            );
          }
          handler.next(response);
        },
        onError: (error, handler) {
          final status = error.response?.statusCode;
          final path = error.requestOptions.path;
          if (kDebugMode) {
            final data = error.response?.data;
            final detail = data is Map ? data['message'] : error.message;
            debugPrint(
              '[API] !! ${status ?? error.type.name} ${error.requestOptions.method} ${error.requestOptions.uri} ($detail)',
            );
          }
          if (status == 401 &&
              !path.endsWith('/login') &&
              !path.endsWith('/logout')) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  String _baseUrl;
  String? _token;
  void Function()? onUnauthorized;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String baseUrl) {
    _baseUrl = baseUrl;
    _dio.options.baseUrl = baseUrl;
  }

  void setToken(String? token) {
    _token = token;
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    _ensureBaseUrl();
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: options,
      );
      return _asMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? data,
    Options? options,
  }) async {
    _ensureBaseUrl();
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        options: options,
      );
      return _asMap(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  void _ensureBaseUrl() {
    if (_baseUrl.isEmpty) {
      throw const ApiException(
        message: 'Alamat server VPS belum diatur.',
      );
    }
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(
      message: 'Format respon server tidak valid.',
    );
  }
}
