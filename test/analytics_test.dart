import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/utils/period_filter.dart';
import 'package:mobile_pos/features/analytics/analytics_repository.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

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
  group('PeriodFilter & formatters', () {
    test('menghasilkan parameter query sesuai ReportController', () {
      expect(
        const PeriodFilter(preset: PeriodPreset.today)
            .toQueryParams(refresh: true),
        {'period': 'today', 'refresh': '1'},
      );
      expect(
        const PeriodFilter(preset: PeriodPreset.days7).toQueryParams(),
        {'days': 7},
      );
      expect(
        PeriodFilter(
          preset: PeriodPreset.custom,
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 6),
        ).toQueryParams(),
        {'start_date': '2026-12-01', 'end_date': '2026-12-06'},
      );
    });

    test('formatCompactRupiah dan formatMultiUnitQty menangani multi-satuan & pecahan', () {
      expect(formatCompactRupiah(1500000), '1.5jt');
      expect(formatCompactRupiah(250000), '250rb');
      expect(formatCompactRupiah(-50000), '-50rb');

      const units = [
        UnitConversion(satuan: 'DUS', pengali: 12),
        UnitConversion(satuan: 'PCS', pengali: 1),
      ];
      expect(formatMultiUnitQty(27, units), '2 DUS 3 PCS');
      expect(formatMultiUnitQty(0.5, units), '0.5 PCS');
      expect(formatMultiUnitQty(-14, units), '-1 DUS 2 PCS');
    });
  });

  group('AnalyticsRepository', () {
    test('memuat finansial, produk, kasir/jam sibuk, dan pelanggan dengan benar', () async {
      final adapter = _StubAdapter((options) {
        final headers = {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        };
        return switch (options.path) {
          '/reports/business-audit' => ResponseBody.fromString(
              '{"success":true,"data":{"finance":{"gross_revenue":1200000,"gross_profit":300000,"cogs":900000,"gross_margin":25,"total_transactions":10,"avg_transaction_value":120000,"cash_sales":900000,"credit_sales":300000,"debt_repayments_received":150000,"return_revenue_adjustment":0,"by_payment_method":[{"metode":"Tunai","jumlah":900000,"transaksi":8},{"metode":"Transfer","jumlah":150000,"transaksi":2}]},"inventory":{"total_item_types":120,"total_physical_stock":540}}}',
              200,
              headers: headers,
            ),
          '/reports/sales-trend' => ResponseBody.fromString(
              '{"success":true,"data":[{"date":"2026-12-05","revenue":500000,"profit":120000,"transactions":4},{"date":"2026-12-06","revenue":700000,"profit":180000,"transactions":6}]}',
              200,
              headers: headers,
            ),
          '/reports/product-analytics' => ResponseBody.fromString(
              '{"success":true,"data":{"top_by_qty":[{"ID_Item":"i1","KodeItem":"U01","NamaItem":"Urea 50kg","category_name":"Pupuk","total_qty":25,"total_revenue":750000,"total_profit":150000,"units":[{"Satuan":"SAK","Pengali":1}]}],"top_by_revenue":[],"top_by_profit":[],"worst_by_qty":[],"categories":[{"category_name":"Pupuk","total_revenue":750000,"total_profit":150000,"total_products":4,"revenue_share_pct":62.5}]}}',
              200,
              headers: headers,
            ),
          '/reports/cashier-performance' => ResponseBody.fromString(
              '{"success":true,"data":{"cashiers":[{"cashier_name":"admin","total_transactions":10,"total_revenue":1200000,"total_profit":300000,"avg_basket_size":120000,"cash_transactions":8,"credit_transactions":2,"revenue_share_pct":100}],"summary":{"top_cashier":"admin"}}}',
              200,
              headers: headers,
            ),
          '/reports/peak-times' => ResponseBody.fromString(
              '{"success":true,"data":{"hourly":[{"hour":9,"hour_label":"09:00","transactions":5,"revenue":600000}],"daily":[{"day_of_week":2,"day_name":"Senin","transactions":6,"revenue":700000}],"busiest_hour":{"hour":"09:00","transactions":5,"revenue":600000},"busiest_day":{"day_name":"Senin","transactions":6,"revenue":700000}}}',
              200,
              headers: headers,
            ),
          '/reports/customer-analytics' => ResponseBody.fromString(
              '{"success":true,"data":{"summary":{"total_active_customers":8,"repeat_customers":5,"repeat_rate_pct":62.5,"total_member_revenue":800000,"umum_transactions":4,"umum_revenue":400000},"top_spenders":[{"id":"c1","name":"Pak Budi","phone":"0812","transaction_count":3,"total_spent":450000,"avg_spent":150000,"current_debt":50000}],"top_repeat_buyers":[]}}',
              200,
              headers: headers,
            ),
          _ => ResponseBody.fromString('{}', 404, headers: headers),
        };
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://monitor.astpos.online/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = AnalyticsRepository(
        ApiClient(baseUrl: 'https://monitor.astpos.online/api/v1', dio: dio),
      );
      const filter = PeriodFilter(preset: PeriodPreset.days7);

      final fin = await repo.fetchFinancial(filter, refresh: true);
      expect(fin.audit.grossRevenue, 1200000);
      expect(fin.audit.byPaymentMethod.length, 2);
      expect(fin.trend.length, 2);

      final prod = await repo.fetchProducts(filter);
      expect(prod.topByQty.single.namaItem, 'Urea 50kg');
      expect(prod.categories.single.revenueSharePct, 62.5);

      final cp = await repo.fetchCashierAndPeak(filter);
      expect(cp.busiestHourLabel, '09:00');
      expect(cp.busiestDayLabel, 'Senin');
      expect(cp.cashiers.single.cashierName, 'admin');

      final cust = await repo.fetchCustomers(filter);
      expect(cust.repeatRatePct, 62.5);
      expect(cust.topSpenders.single.currentDebt, 50000);
    });
  });
}
