import 'package:mobile_pos/core/utils/formatters.dart';

class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  /// Mendukung format `{ data, meta: {...} }` maupun paginator root Laravel (mis. `/customers`).
  factory PaginatedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) fromItem,
  ) {
    final rawList = (json['data'] as List?) ?? const [];
    final items = rawList
        .whereType<Map>()
        .map((e) => fromItem(Map<String, dynamic>.from(e)))
        .toList();

    final meta = json['meta'] is Map
        ? Map<String, dynamic>.from(json['meta'] as Map)
        : json;

    return PaginatedResult<T>(
      items: items,
      currentPage: asInt(meta['current_page'], fallback: 1),
      lastPage: asInt(meta['last_page'], fallback: 1),
      perPage: asInt(meta['per_page'], fallback: items.length),
      total: asInt(meta['total'], fallback: items.length),
    );
  }
}
