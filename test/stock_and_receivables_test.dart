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
          '/reports/receivables' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Customer":"c1","NamaCustomer":"Pak Budi","Alamat":"Jl. Tani 1","Telepon":"081234","LevelHarga":2,"SisaPiutang":350000,"sisa_nota":350000,"jumlah_nota":2,"nota_tertua":"2026-09-25 10:00:00","umur_hari":73,"umur":{"0-30":50000,"31-60":0,"61+":300000}}],"total":25,"summary":{"pelanggan":25,"saldo":900000,"sisa_nota":850000,"umur":{"0-30":200000,"31-60":150000,"61+":500000},"difilter":true}}',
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
          '/inventory/purchases' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Pembelian":"buy1","NomorFaktur":"BUY-20261206","InvoiceAsli":"SUP-99","Tanggal":"2026-12-06 14:00:00","NamaSupplier":"CV Agro","TotalPembelian":1200000,"Keterangan":"Stok awal","Usern":"admin","detail":[{"KodeItem":"U01","NamaItem":"Urea 50kg","Satuan":"SAK","Jumlah":10,"HargaBeliSatuan":120000,"TotalHargaBeli":1200000}]}],"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}',
              200,
              headers: headers,
            ),
          '/inventory/suppliers' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Supplier":"s1","NamaSupplier":"CV Agro","Telepon":"081111","Alamat":"Jl. Gudang 2","Kota":"Medan"}],"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}',
              200,
              headers: headers,
            ),
          '/sales/transactions/search-by-item' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Penjualan":"p9","NomorFaktur":"INV-99","Tanggal":"2026-12-06 15:00:00","NamaCustomer":"Pak Ahmad","TotalPenjualan":280000,"Kasir":"kasir1","Jumlah":2,"Satuan":"SAK"}]}',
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

      final aging = await repo.fetchReceivablesAging(
        umur: '61+',
        sortBy: 'umur',
        page: 1,
        perPage: 20,
      );
      expect(aging.items.single.umurHari, 73);
      expect(aging.items.single.jumlahNota, 2);
      expect(aging.summary.u61Plus, 500000);
      expect(aging.hasMore, isTrue);
      final agingReq = adapter.requests
          .firstWhere((r) => r.path == '/reports/receivables');
      expect(agingReq.queryParameters['umur'], '61+');
      expect(agingReq.queryParameters['sort_by'], 'umur');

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

      final purchases = await repo.fetchPurchases(
        query: 'Agro',
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 7),
      );
      expect(purchases.items.single.namaSupplier, 'CV Agro');
      expect(purchases.items.single.items.single.totalHargaBeli, 1200000);
      final purchReq =
          adapter.requests.firstWhere((r) => r.path == '/inventory/purchases');
      expect(purchReq.queryParameters['date_from'], '2026-12-01');
      expect(purchReq.queryParameters['date_to'], '2026-12-07');

      final suppliers = await repo.fetchSuppliers(query: 'Agro');
      expect(suppliers.items.single.kota, 'Medan');

      final traces = await repo.fetchSalesByItem(itemId: 'i1', days: 90);
      expect(traces.single.nomorFaktur, 'INV-99');
      expect(traces.single.namaCustomer, 'Pak Ahmad');
      final traceReq = adapter.requests
          .firstWhere((r) => r.path == '/sales/transactions/search-by-item');
      expect(traceReq.queryParameters['item_id'], 'i1');
      expect(traceReq.queryParameters['days'], 90);
    });
  });
}
