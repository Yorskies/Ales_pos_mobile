import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/utils/period_filter.dart';
import 'package:mobile_pos/features/analytics/analytics_models.dart';

class AnalyticsRepository {
  AnalyticsRepository(this._client);

  final ApiClient _client;

  Future<FinancialAnalyticsData> fetchFinancial(
    PeriodFilter filter, {
    bool refresh = false,
  }) async {
    final params = filter.toQueryParams(refresh: refresh);
    final results = await Future.wait<Map<String, dynamic>>([
      _client.getJson('/reports/business-audit', queryParameters: params),
      _client.getJson('/reports/sales-trend', queryParameters: params),
    ]);

    final auditRaw = results[0]['data'];
    if (auditRaw is! Map) {
      throw const ApiException(message: 'Data audit finansial tidak valid.');
    }

    final trendRaw = (results[1]['data'] as List?) ?? const [];
    return FinancialAnalyticsData(
      audit: BusinessAuditData.fromJson(Map<String, dynamic>.from(auditRaw)),
      trend: trendRaw
          .whereType<Map>()
          .map((e) => SalesTrendPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Future<ProductAnalyticsData> fetchProducts(
    PeriodFilter filter, {
    bool refresh = false,
  }) async {
    final params = {
      ...filter.toQueryParams(refresh: refresh),
      'limit': 10,
    };
    final res = await _client.getJson(
      '/reports/product-analytics',
      queryParameters: params,
    );
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Data analitik produk tidak valid.');
    }
    return ProductAnalyticsData.fromJson(Map<String, dynamic>.from(data));
  }

  Future<CashierAndPeakData> fetchCashierAndPeak(
    PeriodFilter filter, {
    bool refresh = false,
  }) async {
    final params = filter.toQueryParams(refresh: refresh);
    final results = await Future.wait<Map<String, dynamic>>([
      _client.getJson('/reports/cashier-performance', queryParameters: params),
      _client.getJson('/reports/peak-times', queryParameters: params),
    ]);

    final cashierData = results[0]['data'];
    final peakData = results[1]['data'];
    if (cashierData is! Map || peakData is! Map) {
      throw const ApiException(
        message: 'Data performa kasir & jam sibuk tidak valid.',
      );
    }

    return CashierAndPeakData.fromResponses(
      cashierData: Map<String, dynamic>.from(cashierData),
      peakData: Map<String, dynamic>.from(peakData),
    );
  }

  Future<CustomerAnalyticsData> fetchCustomers(
    PeriodFilter filter, {
    bool refresh = false,
  }) async {
    final params = filter.toQueryParams(refresh: refresh);
    final res = await _client.getJson(
      '/reports/customer-analytics',
      queryParameters: params,
    );
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Data analitik pelanggan tidak valid.');
    }
    return CustomerAnalyticsData.fromJson(Map<String, dynamic>.from(data));
  }
}
