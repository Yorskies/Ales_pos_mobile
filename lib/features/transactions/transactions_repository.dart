import 'package:intl/intl.dart';
import 'package:mobile_pos/core/network/api_client.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/network/paginated_result.dart';
import 'package:mobile_pos/features/transactions/transactions_models.dart';

class TransactionsRepository {
  TransactionsRepository(this._client);

  final ApiClient _client;
  static final _isoDate = DateFormat('yyyy-MM-dd');

  Future<PaginatedResult<TransactionRow>> fetchTransactions({
    String search = '',
    bool hasDebtOnly = false,
    String? metode,
    DateTime? date,
    int page = 1,
    int perPage = 20,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (hasDebtOnly) 'has_debt': 'true',
      if (metode != null && metode.isNotEmpty) 'metode': metode,
      if (date != null) ...{
        'year': date.year,
        'month': date.month,
        'day': date.day,
      },
    };

    final res = await _client.getJson(
      '/reports/transactions',
      queryParameters: params,
    );
    return PaginatedResult.fromJson(res, TransactionRow.fromJson);
  }

  Future<PaginatedResult<ReturnRow>> fetchReturns({
    String search = '',
    DateTime? date,
    int page = 1,
    int perPage = 20,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (date != null) ...{
        'year': date.year,
        'month': date.month,
        'day': date.day,
      },
    };

    final res = await _client.getJson(
      '/reports/returns',
      queryParameters: params,
    );
    return PaginatedResult.fromJson(res, ReturnRow.fromJson);
  }

  Future<ReturnDetail> fetchReturnDetail(String id) async {
    final res = await _client.getJson('/reports/returns/$id');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(message: 'Rincian retur tidak ditemukan.');
    }
    return ReturnDetail.fromJson(Map<String, dynamic>.from(data));
  }

  Future<PaginatedResult<AuditLogEntry>> fetchAuditLogs({
    String search = '',
    String? action,
    String? entityType,
    DateTime? startDate,
    DateTime? endDate,
    int page = 1,
    int perPage = 20,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (action != null && action.isNotEmpty) 'action': action,
      if (entityType != null && entityType.isNotEmpty) 'entity_type': entityType,
      if (startDate != null) 'start_date': _isoDate.format(startDate),
      if (endDate != null) 'end_date': _isoDate.format(endDate),
    };

    final res = await _client.getJson(
      '/audit-logs',
      queryParameters: params,
    );
    return PaginatedResult.fromJson(res, AuditLogEntry.fromJson);
  }
}
