import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_repository.dart';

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
  group('StockReceivablesRepository', () {
    test('memuat stock-alerts, item detail, receivables, debtors (root paginator), dan cicilan', () async {
      final adapter = _StubAdapter((options) {
        final headers = {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        };
        return switch (options.path) {
          '/inventory/stock-alerts' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Item":"i1","KodeItem":"U01","NamaItem":"Urea 50kg","NamaKategori":"Pupuk","SisaStok":0,"batas_efektif":5,"status":"habis","terjual_dasar":18,"terakhir_terjual":"2026-12-06 08:00:00","item_details":[{"Satuan":"SAK","Pengali":1,"HargaModal":120000,"HargaJual1":140000,"HargaJual2":135000}]}],"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}',
              200,
              headers: headers,
            ),
          '/inventory/items/i1' => ResponseBody.fromString(
              '{"success":true,"data":{"ID_Item":"i1","KodeItem":"U01","NamaItem":"Urea 50kg","NamaKategori":"Pupuk","SisaStok":0,"MinStok":5,"HargaBeli":120000,"HargaJual":140000,"Keterangan":"Subsidi","item_details":[{"Satuan":"SAK","Pengali":1,"HargaModal":120000,"HargaJual1":140000,"HargaJual2":135000,"BarcodeNumber":"899001"}]}}',
              200,
              headers: headers,
            ),
          '/reports/receivables-summary' => ResponseBody.fromString(
              '{"success":true,"data":{"total_piutang":500000,"total_pelanggan":2,"avg_piutang":250000,"max_piutang":350000,"top_debtor":{"ID_Customer":"c1","NamaCustomer":"Pak Budi","SisaPiutang":350000,"Telepon":"081234"}}}',
              200,
              headers: headers,
            ),
          '/customers' => ResponseBody.fromString(
              '{"data":[{"ID_Customer":"c1","NamaCustomer":"Pak Budi","Alamat":"Jl. Tani 1","Telepon":"081234","LevelHarga":2,"SisaPiutang":350000}],"current_page":1,"last_page":2,"per_page":20,"total":22}',
              200,
              headers: headers,
            ),
          '/customers/repayments/history' => ResponseBody.fromString(
              '{"success":true,"data":[{"id":"rep1","NomorBukti":"BYR-2612-001","MetodeBayar":"Transfer","NoReferensi":"TRF1","Usern":"admin","JumlahBayar":100000,"SisaPiutangSebelumnya":450000,"SisaPiutangSekarang":350000,"Keterangan":"Cicilan 1","created_at":"2026-12-06 09:00:00","customer":{"ID_Customer":"c1","NamaCustomer":"Pak Budi"}}],"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}',
              200,
              headers: headers,
            ),
          '/customers/c1/unpaid-transactions' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Penjualan":"p1","NomorFaktur":"INV-11","Tanggal":"2026-12-01 10:00:00","TotalPenjualan":400000,"TotalPiutang":300000,"Usern":"kasir1"}],"saldo_pelanggan":350000,"saldo_di_luar_nota":50000}',
              200,
              headers: headers,
            ),
          '/customers/c1/repayments' => ResponseBody.fromString(
              '{"success":true,"data":[{"id":"rep1","NomorBukti":"BYR-2612-001","MetodeBayar":"Tunai","Usern":"admin","JumlahBayar":100000,"SisaPiutangSebelumnya":450000,"SisaPiutangSekarang":350000,"Keterangan":"Cicilan","created_at":"2026-12-06 09:00:00"}],"meta":{"current_page":1,"last_page":1,"per_page":25,"total":1}}',
              200,
              headers: headers,
            ),
          _ => ResponseBody.fromString('{}', 404, headers: headers),
        };
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://monitor.astpos.online/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = StockReceivablesRepository(
        ApiClient(baseUrl: 'https://monitor.astpos.online/api/v1', dio: dio),
      );

      final alerts = await repo.fetchStockAlerts(status: 'habis', query: 'Urea');
      expect(alerts.items.single.isHabis, isTrue);
      expect(alerts.items.single.terjualDasar, 18);

      final detail = await repo.fetchItemDetail('i1');
      expect(detail.itemDetails.single.hargaJual2, 135000);
      expect(detail.itemDetails.single.barcodeNumber, '899001');

      final summary = await repo.fetchReceivablesSummary();
      expect(summary.totalPiutang, 500000);
      expect(summary.topDebtor?.nama, 'Pak Budi');

      final debtors = await repo.fetchDebtors(query: 'Budi');
      expect(debtors.items.single.sisaPiutang, 350000);
      expect(debtors.total, 22);
      expect(debtors.hasMore, isTrue);

      final repayments = await repo.fetchRepaymentsHistory();
      expect(repayments.items.single.customerName, 'Pak Budi');
      expect(repayments.items.single.jumlahBayar, 100000);

      final debtDetail = await repo.fetchCustomerDebtDetail('c1');
      expect(debtDetail.saldoPelanggan, 350000);
      expect(debtDetail.saldoDiLuarNota, 50000);
      expect(debtDetail.unpaidTransactions.single.nomorFaktur, 'INV-11');
      expect(debtDetail.repayments.single.nomorBukti, 'BYR-2612-001');
    });
  });
}
