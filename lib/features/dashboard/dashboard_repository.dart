import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';
import 'package:mobile_pos/features/dashboard/dashboard_models.dart';

class DashboardRepository {
  DashboardRepository(this._client);

  final ApiClient _client;

  Future<DashboardData> fetchDashboard({bool forceRefresh = false}) async {
    final auditParams = <String, dynamic>{
      'period': 'today',
      if (forceRefresh) 'refresh': '1',
    };

    final results = await Future.wait<Object?>([
      _fetchSummary(),
      _fetchSyncStatus().then<SyncStatus?>((v) => v, onError: (_) => null),
      _fetchTodayFinance(auditParams)
          .then<TodayFinanceAudit?>((v) => v, onError: (_) => null),
      _fetchStockAlerts()
          .then<StockAlertSummary?>((v) => v, onError: (_) => null),
    ]);

    return DashboardData(
      summary: results[0]! as DashboardSummary,
      syncStatus: results[1] as SyncStatus?,
      todayFinance: results[2] as TodayFinanceAudit?,
      stockAlerts: results[3] as StockAlertSummary?,
    );
  }

  Future<DashboardSummary> _fetchSummary() async {
    final res = await _client.getJson('/dashboard/summary');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Gagal memuat ringkasan beranda.');
    }
    return DashboardSummary.fromJson(Map<String, dynamic>.from(data));
  }

  Future<SyncStatus> _fetchSyncStatus() async {
    final res = await _client.getJson('/sync/status');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Status sinkronisasi tidak tersedia.');
    }
    return SyncStatus.fromJson(Map<String, dynamic>.from(data));
  }

  Future<TodayFinanceAudit> _fetchTodayFinance(
    Map<String, dynamic> queryParameters,
  ) async {
    final res = await _client.getJson(
      '/reports/business-audit',
      queryParameters: queryParameters,
    );
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Audit harian tidak tersedia.');
    }
    return TodayFinanceAudit.fromJson(Map<String, dynamic>.from(data));
  }

  Future<StockAlertSummary> _fetchStockAlerts() async {
    final res = await _client.getJson('/inventory/stock-alerts/summary');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Ringkasan stok tidak tersedia.');
    }
    return StockAlertSummary.fromJson(Map<String, dynamic>.from(data));
  }
}
