import 'package:intl/intl.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/network/paginated_result.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';

class StockReceivablesRepository {
  StockReceivablesRepository(this._client);

  final ApiClient _client;
  static final _isoDate = DateFormat('yyyy-MM-dd');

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

  Future<ReceivablesAgingPage> fetchReceivablesAging({
    String query = '',
    String? umur,
    String sortBy = 'SisaPiutang',
    String sortOrder = 'desc',
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/reports/receivables',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        'sort_by': sortBy,
        'sort_order': sortOrder,
        if (umur != null && umur.isNotEmpty) 'umur': umur,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final rawData = (res['data'] as List?) ?? const [];
    final total = (res['total'] is num)
        ? (res['total'] as num).toInt()
        : int.tryParse(res['total']?.toString() ?? '') ?? rawData.length;
    final lastPage = total > 0 ? (total / perPage).ceil() : 1;
    final rawSummary = res['summary'] is Map
        ? Map<String, dynamic>.from(res['summary'] as Map)
        : const <String, dynamic>{};

    return ReceivablesAgingPage(
      items: rawData
          .whereType<Map>()
          .map((e) => DebtorCustomer.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      currentPage: page,
      lastPage: lastPage,
      perPage: perPage,
      total: total,
      summary: ReceivablesAgingSummary.fromJson(rawSummary),
    );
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

  Future<PaginatedResult<PurchaseRecord>> fetchPurchases({
    String query = '',
    DateTime? dateFrom,
    DateTime? dateTo,
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/inventory/purchases',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (dateFrom != null) 'date_from': _isoDate.format(dateFrom),
        if (dateTo != null) 'date_to': _isoDate.format(dateTo),
      },
    );
    return PaginatedResult.fromJson(res, PurchaseRecord.fromJson);
  }

  Future<PaginatedResult<SupplierItem>> fetchSuppliers({
    String query = '',
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _client.getJson(
      '/inventory/suppliers',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return PaginatedResult.fromJson(res, SupplierItem.fromJson);
  }

  Future<List<ItemSaleTrace>> fetchSalesByItem({
    required String itemId,
    int days = 30,
  }) async {
    final res = await _client.getJson(
      '/sales/transactions/search-by-item',
      queryParameters: {'item_id': itemId, 'days': days},
    );
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => ItemSaleTrace.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
