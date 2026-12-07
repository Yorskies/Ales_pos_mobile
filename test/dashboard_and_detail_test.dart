import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/sync_status_banner.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';
import 'package:mobile_pos/features/daily_recap/daily_recap_models.dart';
import 'package:mobile_pos/features/dashboard/dashboard_repository.dart';
import 'package:mobile_pos/features/transactions/transaction_detail_models.dart';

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
  group('describeSyncStatus & formatSyncTimestamp', () {
    test('memformat waktu toko tanpa menggeser zona waktu', () {
      expect(formatSyncTimestamp('2026-11-26 14:15:00'), '26/11 14:15');
    });

    test('mengembalikan tone ok / warn / error / null sesuai aturan web', () {
      expect(
        describeSyncStatus(
          const SyncStatus(
            mode: 'cloud',
            aktif: false,
            waktu: null,
            terlambat: false,
            galat: null,
          ),
        ),
        isNull,
      );

      final cloudOk = describeSyncStatus(
        const SyncStatus(
          mode: 'cloud',
          aktif: true,
          waktu: '2026-12-06 02:05:00',
          terlambat: false,
          galat: null,
        ),
      );
      expect(cloudOk?.tone, SyncTone.ok);
      expect(cloudOk?.label, 'Data per 06/12 02:05');

      final cloudLate = describeSyncStatus(
        const SyncStatus(
          mode: 'cloud',
          aktif: true,
          waktu: '2026-12-06 00:05:00',
          terlambat: true,
          galat: null,
        ),
      );
      expect(cloudLate?.tone, SyncTone.warn);
      expect(cloudLate?.description, contains('terlambat'));

      final storeError = describeSyncStatus(
        const SyncStatus(
          mode: 'toko',
          aktif: true,
          waktu: '2026-12-06 01:00:00',
          terlambat: false,
          galat: 'Timeout koneksi VPS',
        ),
      );
      expect(storeError?.tone, SyncTone.error);
      expect(storeError?.label, 'Cloud gagal');
    });
  });

  group('TransactionDetail', () {
    test('menghitung laba item tersimpan dan fallback selisih harga modal', () {
      final detail = TransactionDetail.fromJson({
        'header': {
          'ID_Penjualan': 'trx-1',
          'NomorFaktur': 'INV-001',
          'Tanggal': '2026-12-06 08:30:00',
          'NamaCustomer': 'Budi',
          'Usern': 'admin',
          'TotalPenjualan': '200000',
          'TotalBayar': '100000',
          'TotalPiutang': '100000',
          'Cash': '0',
          'MetodeBayar': 'Piutang',
        },
        'items': [
          {
            'KodeItem': 'A01',
            'NamaItem': 'Pupuk Urea',
            'Jumlah': '2',
            'Satuan': 'SAK',
            'HargaBeliSatuan': '50000',
            'TotalHargaBeli': '100000',
            'HargaJualSatuan': '65000',
            'TotalHargaJual': '130000',
            'ProfitItem': '30000',
          },
          {
            'KodeItem': 'B02',
            'NamaItem': 'Benih Jagung',
            'Jumlah': 1,
            'Satuan': 'PACK',
            'HargaBeliSatuan': 50000,
            'HargaJualSatuan': 70000,
            'TotalHargaJual': 70000,
            'ProfitItem': null,
          },
        ],
      });

      expect(detail.header.isCash, isFalse);
      expect(detail.header.isLunas, isFalse);
      expect(detail.items[0].profit, 30000);
      expect(detail.items[1].profit, 20000);
      expect(detail.totalCost, 150000);
      expect(detail.totalProfit, 50000);
      expect(detail.totalMarginPct, closeTo(25.0, 0.01));
    });
  });

  group('DashboardRepository', () {
    test('memuat 4 endpoint paralel dan mengirim refresh=1 saat forceRefresh', () async {
      final adapter = _StubAdapter((options) {
        final headers = {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        };
        return switch (options.path) {
          '/dashboard/summary' => ResponseBody.fromString(
              '{"success":true,"data":{"total_penjualan_hari_ini":500000,"penyesuaian_retur_hari_ini":0,"total_transaksi_hari_ini":4,"per_metode_bayar_hari_ini":[{"metode":"Tunai","penjualan":300000,"pelunasan":50000,"jumlah":350000,"transaksi":3,"jumlah_pelunasan":1},{"metode":"Transfer","penjualan":200000,"pelunasan":0,"jumlah":200000,"transaksi":1,"jumlah_pelunasan":0}],"total_pelanggan":20,"total_piutang_tertunda":150000,"jumlah_faktur_tertunda":2,"recent_transactions":[{"id":"1","no_bukti":"INV-1","nama_pelanggan":"UMUM","nominal":125000,"kasir":"admin","waktu":"2026-12-06 09:00:00","tipe":"Tunai","metode":"Transfer","lunas":false}]}}',
              200,
              headers: headers,
            ),
          '/sync/status' => ResponseBody.fromString(
              '{"success":true,"data":{"mode":"cloud","aktif":true,"waktu":"2026-12-06 09:05:00","terlambat":false,"galat":null}}',
              200,
              headers: headers,
            ),
          '/reports/business-audit' => ResponseBody.fromString(
              '{"success":true,"data":{"finance":{"gross_revenue":500000,"gross_profit":100000,"gross_margin":20,"cash_sales":350000,"credit_sales":150000,"debt_repayments_received":0}}}',
              200,
              headers: headers,
            ),
          '/inventory/stock-alerts/summary' => ResponseBody.fromString(
              '{"success":true,"data":{"habis":3,"menipis":7,"total":10,"window_days":30}}',
              200,
              headers: headers,
            ),
          _ => ResponseBody.fromString('{}', 404, headers: headers),
        };
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://monitor.astpos.online/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = DashboardRepository(
        ApiClient(baseUrl: 'https://monitor.astpos.online/api/v1', dio: dio),
      );

      final data = await repo.fetchDashboard(forceRefresh: true);

      expect(data.summary.totalPenjualanHariIni, 500000);
      expect(data.summary.recentTransactions.single.noBukti, 'INV-1');
      expect(data.summary.recentTransactions.single.metode, 'Transfer');
      expect(data.summary.perMetodeBayarHariIni.length, 2);
      expect(data.summary.perMetodeBayarHariIni[0].pelunasan, 50000);
      expect(data.summary.perMetodeBayarHariIni[0].jumlahPelunasan, 1);
      expect(data.todayFinance?.grossProfit, 100000);
      expect(data.stockAlerts?.habis, 3);
      expect(data.syncStatus?.isCloudMirror, isTrue);

      final auditReq = adapter.requests
          .firstWhere((r) => r.path == '/reports/business-audit');
      expect(auditReq.queryParameters['period'], 'today');
      expect(auditReq.queryParameters['refresh'], '1');
    });
  });

  group('DailyRecapData', () {
    test('mem-parsing rincian non-tunai, tutup kasir, dan deteksi perubahan', () {
      final recap = DailyRecapData.fromJson({
        'date': '2026-12-07',
        'ringkasan': {
          'transaksi': 5,
          'omzet_nota': 750000,
          'piutang_baru': 100000,
          'nota_diubah': 1,
        },
        'per_metode': [
          {
            'metode': 'Tunai',
            'penjualan': 400000,
            'pelunasan': 50000,
            'tukar_tambah': 0,
            'retur_keluar': 20000,
            'bersih': 430000,
          },
          {
            'metode': 'Transfer',
            'penjualan': 250000,
            'pelunasan': 0,
            'tukar_tambah': 0,
            'retur_keluar': 0,
            'bersih': 250000,
          },
        ],
        'total': {
          'penjualan': 650000,
          'pelunasan': 50000,
          'tukar_tambah': 0,
          'retur_keluar': 20000,
          'bersih': 680000,
        },
        'per_kasir': [
          {
            'kasir': 'kasir1',
            'transaksi': 5,
            'Tunai': 430000,
            'Transfer': 250000,
            'QRIS': 0,
            'bersih': 680000,
          },
        ],
        'rincian_non_tunai': [
          {
            'sumber': 'penjualan',
            'id': 'p2',
            'nomor': 'INV-02',
            'waktu': '2026-12-07 10:15:00',
            'pelanggan': 'Pak Joko',
            'kasir': 'kasir1',
            'metode': 'Transfer',
            'no_referensi': 'BCA-9988',
            'jumlah': 250000,
          },
        ],
        'penutupan': {
          'modal_awal': 200000,
          'tunai_dihitung': 625000,
          'tunai_sistem': 430000,
          'selisih': -5000,
          'catatan': 'Kurang receh',
          'closed_by': 'admin',
          'updated_at': '2026-12-07 17:00:00',
          'berubah_sejak_tutup': true,
        },
        'perubahan': [
          {
            'aksi': 'update',
            'nomor': 'INV-01',
            'oleh': 'admin',
            'waktu': '2026-12-07 17:10:00',
          },
        ],
      });

      expect(recap.total.bersih, 680000);
      expect(recap.rincianNonTunai.single.noReferensi, 'BCA-9988');
      expect(recap.rincianNonTunai.single.isPenjualan, isTrue);
      expect(recap.penutupan?.kasSeharusnya, 630000);
      expect(recap.penutupan?.selisih, -5000);
      expect(recap.penutupan?.berubahSejakTutup, isTrue);
      expect(recap.perubahan.single.nomor, 'INV-01');
    });
  });
}
