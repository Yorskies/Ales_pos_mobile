import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/features/transactions/transactions_models.dart';
import 'package:mobile_pos/features/transactions/transactions_repository.dart';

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
  group('Audit diff & flatten', () {
    test('meratakan nested map/list dan hanya menampilkan yang berubah pada update', () {
      final before = {
        'TotalPenjualan': 100000,
        'NamaCustomer': 'Budi',
        'items': [
          {'NamaItem': 'Urea', 'Jumlah': 1},
        ],
      };
      final after = {
        'TotalPenjualan': 150000,
        'NamaCustomer': 'Budi',
        'items': [
          {'NamaItem': 'Urea', 'Jumlah': 2},
        ],
      };

      final diff = diffAuditValues(before, after, 'update');
      expect(diff.map((d) => d.path).toList(), [
        'TotalPenjualan',
        'items[1].Jumlah',
      ]);
      expect(diff[0].before, '100000');
      expect(diff[0].after, '150000');
      expect(diff[1].before, '1');
      expect(diff[1].after, '2');
    });

    test('menyertakan seluruh field saat aksi delete', () {
      final before = {'NomorFaktur': 'INV-99', 'TotalPenjualan': 50000};
      final diff = diffAuditValues(before, null, 'delete');
      expect(diff.length, 2);
      expect(diff.every((r) => r.after == null), isTrue);
    });
  });

  group('TransactionsRepository & model parsing', () {
    test('mengirim parameter filter transaksi, retur, dan audit dengan benar', () async {
      final adapter = _StubAdapter((options) {
        final headers = {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        };
        return switch (options.path) {
          '/reports/transactions' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Penjualan":"p1","NomorFaktur":"INV-10","Tanggal":"2026-12-06 10:00:00","NamaCustomer":"Pak Eko","Usern":"kasir1","TotalPenjualan":"200000","TotalPiutang":"50000","Cash":"0","MetodeBayar":"QRIS","NoReferensi":"QR-771","Profit":"40000.00","item_preview":{"lines":[{"nama":"Pupuk NPK","kode":"NPK","jumlah":2,"satuan":"SAK","tipe":null,"cocok":true}],"total_lines":3,"hidden_count":2}}],"meta":{"current_page":1,"last_page":2,"per_page":20,"total":25}}',
              200,
              headers: headers,
            ),
          '/reports/returns' => ResponseBody.fromString(
              '{"success":true,"data":[{"ID_Retur":"r1","NomorRetur":"RET-01","Tanggal":"2026-12-06 11:00:00","NamaCustomer":"Pak Eko","Kasir":"admin","TotalNilaiRetur":"50000","TotalNilaiPengganti":"60000","MetodePenyelesaian":"tukar","Keterangan":"Kemasan sobek","item_preview":{"lines":[{"nama":"Bibit Padi","kode":"BP1","jumlah":1,"satuan":"PACK","tipe":"Returned","cocok":false}],"total_lines":1,"hidden_count":0}}],"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}',
              200,
              headers: headers,
            ),
          '/audit-logs' => ResponseBody.fromString(
              '{"success":true,"data":[{"id":7,"username":"admin","action":"delete","entity_type":"penjualan","entity_id":"p9","entity_label":"INV-09","before":{"TotalPenjualan":80000},"after":null,"ip_address":"127.0.0.1","created_at":"2026-12-06 11:30:00"}],"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}',
              200,
              headers: headers,
            ),
          _ => ResponseBody.fromString('{}', 404, headers: headers),
        };
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://monitor.astpos.online/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = TransactionsRepository(
        ApiClient(baseUrl: 'https://monitor.astpos.online/api/v1', dio: dio),
      );

      final date = DateTime(2026, 12, 6);
      final sales = await repo.fetchTransactions(
        search: 'NPK',
        hasDebtOnly: true,
        metode: 'QRIS',
        date: date,
      );
      expect(sales.items.single.nomorFaktur, 'INV-10');
      expect(sales.items.single.metodeBayar, 'QRIS');
      expect(sales.items.single.noReferensi, 'QR-771');
      expect(sales.items.single.marginPct, closeTo(20.0, 0.01));
      expect(sales.items.single.itemPreview?.hiddenCount, 2);
      expect(sales.hasMore, isTrue);

      final salesReq = adapter.requests[0];
      expect(salesReq.queryParameters['search'], 'NPK');
      expect(salesReq.queryParameters['has_debt'], 'true');
      expect(salesReq.queryParameters['metode'], 'QRIS');
      expect(salesReq.queryParameters['year'], 2026);
      expect(salesReq.queryParameters['month'], 12);
      expect(salesReq.queryParameters['day'], 6);

      final returns = await repo.fetchReturns(date: date);
      expect(returns.items.single.nomorRetur, 'RET-01');
      expect(returns.items.single.totalNilaiRetur, 50000);

      final logs = await repo.fetchAuditLogs(
        action: 'delete',
        entityType: 'penjualan',
        startDate: date,
        endDate: date,
      );
      expect(logs.items.single.actionLabel, 'Dihapus');
      expect(logs.items.single.entityTypeLabel, 'Transaksi Penjualan');
      expect(auditEntityLabels['tutup_kasir'], 'Tutup Kasir');
      expect(adapter.requests[2].queryParameters['start_date'], '2026-12-06');
      expect(adapter.requests[2].queryParameters['end_date'], '2026-12-06');
    });
  });
}
