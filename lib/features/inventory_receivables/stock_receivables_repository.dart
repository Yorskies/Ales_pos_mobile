import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/network/paginated_result.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';

class StockReceivablesRepository {
  StockReceivablesRepository(this._client);

  final ApiClient _client;

  Future<PaginatedResult<StockAlertItem>> fetchStockAlerts({
    String status = 'all',
    String query = '',
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/inventory/stock-alerts',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (status == 'habis' || status == 'menipis') 'status': status,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return PaginatedResult.fromJson(res, StockAlertItem.fromJson);
  }

  Future<PaginatedResult<InventoryItem>> searchItems({
    String query = '',
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/inventory/items/search',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return PaginatedResult.fromJson(res, InventoryItem.fromJson);
  }

  Future<InventoryItem> fetchItemDetail(String id) async {
    final res = await _client.getJson('/inventory/items/$id');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Detail barang tidak ditemukan.');
    }
    return InventoryItem.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ReceivablesSummary> fetchReceivablesSummary() async {
    final res = await _client.getJson('/reports/receivables-summary');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Ringkasan piutang tidak ditemukan.');
    }
    return ReceivablesSummary.fromJson(Map<String, dynamic>.from(data));
  }

  Future<PaginatedResult<DebtorCustomer>> fetchDebtors({
    String query = '',
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/customers',
      queryParameters: {
        'has_debt': '1',
        'page': page,
        'per_page': perPage,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return PaginatedResult.fromJson(res, DebtorCustomer.fromJson);
  }

  Future<PaginatedResult<DebtRepaymentEntry>> fetchRepaymentsHistory({
    String query = '',
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/customers/repayments/history',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return PaginatedResult.fromJson(res, DebtRepaymentEntry.fromJson);
  }

  Future<CustomerDebtDetail> fetchCustomerDebtDetail(String customerId) async {
    final results = await Future.wait<Map<String, dynamic>>([
      _client.getJson('/customers/$customerId/unpaid-transactions'),
      _client.getJson(
        '/customers/$customerId/repayments',
        queryParameters: const {'per_page': 25},
      ),
    ]);

    final unpaidRes = results[0];
    final rawUnpaid = (unpaidRes['data'] as List?) ?? const [];
    final repaymentsRes = results[1];
    final rawRepayments = (repaymentsRes['data'] as List?) ?? const [];

    return CustomerDebtDetail(
      unpaidTransactions: rawUnpaid
          .whereType<Map>()
          .map(
            (e) => UnpaidTransactionItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      saldoPelanggan: (unpaidRes['saldo_pelanggan'] is num)
          ? (unpaidRes['saldo_pelanggan'] as num).toDouble()
          : double.tryParse(unpaidRes['saldo_pelanggan']?.toString() ?? '') ?? 0,
      saldoDiLuarNota: (unpaidRes['saldo_di_luar_nota'] is num)
          ? (unpaidRes['saldo_di_luar_nota'] as num).toDouble()
          : double.tryParse(unpaidRes['saldo_di_luar_nota']?.toString() ?? '') ??
              0,
      repayments: rawRepayments
          .whereType<Map>()
          .map((e) => DebtRepaymentEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
