import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/network/paginated_result.dart';
import 'package:mobile_pos/core/storage/secure_storage_service.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/auth/auth_repository.dart';

class _InMemorySecureStorage extends SecureStorageService {
  String? token;
  String? baseUrl;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<String?> readBaseUrl() async => baseUrl;

  @override
  Future<void> saveBaseUrl(String value) async => baseUrl = value;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AppConfig.normalizeBaseUrl', () {
    test('menambahkan https dan /api/v1 otomatis', () {
      expect(
        AppConfig.normalizeBaseUrl('pos.example.com'),
        'https://pos.example.com/api/v1',
      );
      expect(
        AppConfig.normalizeBaseUrl('https://pos.example.com/'),
        'https://pos.example.com/api/v1',
      );
      expect(
        AppConfig.normalizeBaseUrl('https://pos.example.com/api/'),
        'https://pos.example.com/api/v1',
      );
      expect(
        AppConfig.normalizeBaseUrl('http://192.168.1.10:8000/api/v1/'),
        'http://192.168.1.10:8000/api/v1',
      );
    });

    test('mengembalikan null untuk input kosong atau tidak valid', () {
      expect(AppConfig.normalizeBaseUrl(''), isNull);
      expect(AppConfig.normalizeBaseUrl('   '), isNull);
      expect(AppConfig.normalizeBaseUrl('https://'), isNull);
    });
  });

  group('Formatters', () {
    test('asDouble dan asInt aman terhadap string, num, dan null', () {
      expect(asDouble('12500.50'), 12500.5);
      expect(asDouble(42), 42.0);
      expect(asDouble(null, fallback: -1), -1.0);
      expect(asDouble('bukan angka', fallback: 5), 5.0);

      expect(asInt('12.00'), 12);
      expect(asInt(7.9), 7);
      expect(asInt(null, fallback: 1), 1);
    });
  });

  group('PaginatedResult.fromJson', () {
    test('membaca format { data, meta } standar ApiResponseTrait', () {
      final result = PaginatedResult.fromJson(
        {
          'success': true,
          'data': [
            {'id': 1, 'name': 'A'},
            {'id': 2, 'name': 'B'},
          ],
          'meta': {
            'current_page': 1,
            'last_page': 3,
            'per_page': 2,
            'total': 6,
          },
        },
        (item) => item['name'] as String,
      );

      expect(result.items, ['A', 'B']);
      expect(result.currentPage, 1);
      expect(result.lastPage, 3);
      expect(result.total, 6);
      expect(result.hasMore, isTrue);
    });

    test('membaca format paginator root Laravel (endpoint /customers)', () {
      final result = PaginatedResult.fromJson(
        {
          'data': [
            {'ID_Customer': 'c1', 'NamaCustomer': 'Budi'},
          ],
          'current_page': 2,
          'last_page': 2,
          'per_page': 10,
          'total': 11,
        },
        (item) => item['NamaCustomer'] as String,
      );

      expect(result.items, ['Budi']);
      expect(result.currentPage, 2);
      expect(result.lastPage, 2);
      expect(result.total, 11);
      expect(result.hasMore, isFalse);
    });
  });

  group('UserProfile.isAdmin', () {
    test('mengikuti aturan backend User::isAdmin (Kasir 0 atau N)', () {
      expect(
        UserProfile.fromJson({'Usern': 'admin', 'Kasir': '0'}).isAdmin,
        isTrue,
      );
      expect(
        UserProfile.fromJson({'Usern': 'admin', 'Kasir': 0}).isAdmin,
        isTrue,
      );
      expect(
        UserProfile.fromJson({'Usern': 'owner', 'Kasir': 'N'}).isAdmin,
        isTrue,
      );
      expect(
        UserProfile.fromJson({'Usern': 'owner', 'Kasir': 'n'}).isAdmin,
        isTrue,
      );
      expect(
        UserProfile.fromJson({'Usern': 'kasir1', 'Kasir': '1'}).isAdmin,
        isFalse,
      );
      expect(
        UserProfile.fromJson({'Usern': 'kasir2', 'Kasir': 'Y'}).isAdmin,
        isFalse,
      );
    });
  });

  group('ApiException.fromDioException', () {
    test('mengekstrak pesan 422 walaupun key validasi adalah Usern/Passw', () {
      final req = RequestOptions(path: '/login');
      final dioError = DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 422,
          data: {
            'success': false,
            'message': 'Validasi gagal',
            'errors': {
              'Passw': ['Password salah.'],
            },
          },
        ),
      );

      final parsed = ApiException.fromDioException(dioError);
      expect(parsed.statusCode, 422);
      expect(parsed.message, 'Password salah.');
    });

    test('mengubah 429 menjadi pesan rate limit yang ramah', () {
      final req = RequestOptions(path: '/login');
      final dioError = DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: req, statusCode: 429),
      );

      final parsed = ApiException.fromDioException(dioError);
      expect(parsed.isRateLimited, isTrue);
      expect(parsed.message, contains('Terlalu banyak percobaan'));
    });
  });

  group('AuthRepository guard non-admin', () {
    test('menolak login akun kasir dan mencabut token via /logout', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://pos.example.com/api/v1'));
      final adapter = _FakeAdapter((options) {
        if (options.path == '/login') {
          return ResponseBody.fromString(
            '{"success":true,"data":{"user":{"ID_User":"u2","Usern":"kasir","NamaUser":"Kasir 1","Kasir":"1"},"token":"tok-kasir"}}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          '{"success":true,"message":"Logout berhasil"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      dio.httpClientAdapter = adapter;

      final client = ApiClient(
        baseUrl: 'https://pos.example.com/api/v1',
        dio: dio,
      );
      final repo = AuthRepository(client);

      await expectLater(
        repo.login(username: 'kasir', password: 'secret'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('Admin/Owner')),
        ),
      );

      expect(adapter.requests.map((r) => r.path), ['/login', '/logout']);
      expect(adapter.requests.last.headers['Authorization'], 'Bearer tok-kasir');
    });
  });

  group('AuthNotifier lifecycle (login, persist sesi, restore, logout)', () {
    test('login admin, simpan token, pulihkan sesi saat restart, dan logout bersih', () async {
      final storage = _InMemorySecureStorage();
      final adapter = _FakeAdapter((options) {
        if (options.path == '/login') {
          return ResponseBody.fromString(
            '{"success":true,"data":{"user":{"ID_User":"u1","Usern":"admin","NamaUser":"Owner","Kasir":"0"},"token":"tok-admin-123"}}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        if (options.path == '/me') {
          return ResponseBody.fromString(
            '{"success":true,"data":{"ID_User":"u1","Usern":"admin","NamaUser":"Owner","Kasir":"0"}}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        if (options.path == '/logout') {
          return ResponseBody.fromString(
            '{"success":true,"message":"Logout berhasil"}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      ApiClient makeClient() {
        final dio = Dio()..httpClientAdapter = adapter;
        return ApiClient(dio: dio);
      }

      // 1. Login pertama kali
      final container1 = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(makeClient()),
        ],
      );
      addTearDown(container1.dispose);

      await container1.read(authProvider.notifier).restoreSession();
      expect(container1.read(authProvider).status, AuthStatus.unauthenticated);

      await container1.read(authProvider.notifier).login(
            rawBaseUrl: 'https://monitor.astpos.online',
            username: 'admin',
            password: 'secret',
          );

      final loggedIn = container1.read(authProvider);
      expect(loggedIn.status, AuthStatus.authenticated);
      expect(loggedIn.user?.username, 'admin');
      expect(storage.token, 'tok-admin-123');
      expect(storage.baseUrl, 'https://monitor.astpos.online/api/v1');

      // 2. Simulasi restart aplikasi (container & ApiClient baru, storage sama)
      final container2 = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(makeClient()),
        ],
      );
      addTearDown(container2.dispose);

      await container2.read(authProvider.notifier).restoreSession();

      final restored = container2.read(authProvider);
      expect(restored.status, AuthStatus.authenticated);
      expect(restored.user?.displayName, 'Owner');
      expect(adapter.requests.last.path, '/me');
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer tok-admin-123',
      );

      // 3. Logout bersih: cabut token di server + hapus dari storage & client
      await container2.read(authProvider.notifier).logout();

      expect(container2.read(authProvider).status, AuthStatus.unauthenticated);
      expect(storage.token, isNull);
      expect(container2.read(apiClientProvider).token, isNull);
      expect(adapter.requests.last.path, '/logout');
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer tok-admin-123',
      );

      // 4. Restart setelah logout langsung unauthenticated tanpa hit /me
      final requestCountAfterLogout = adapter.requests.length;
      final container3 = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(makeClient()),
        ],
      );
      addTearDown(container3.dispose);

      await container3.read(authProvider.notifier).restoreSession();
      expect(container3.read(authProvider).status, AuthStatus.unauthenticated);
      expect(adapter.requests.length, requestCountAfterLogout);
    });
  });
}
