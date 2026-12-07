import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/network/paginated_result.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/transactions/transactions_models.dart';
import 'package:mobile_pos/features/transactions/transactions_repository.dart';

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(ref.watch(apiClientProvider)),
);

class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.total = 0,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
  });

  final List<T> items;
  final int page;
  final bool hasMore;
  final int total;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  PagedState<T> copyWith({
    List<T>? items,
    int? page,
    bool? hasMore,
    int? total,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
  }) {
    return PagedState<T>(
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SalesListState {
  const SalesListState({
    this.paged = const PagedState<TransactionRow>(),
    this.search = '',
    this.hasDebtOnly = false,
    this.metode,
    this.date,
  });

  final PagedState<TransactionRow> paged;
  final String search;
  final bool hasDebtOnly;
  final String? metode;
  final DateTime? date;

  SalesListState copyWith({
    PagedState<TransactionRow>? paged,
    String? search,
    bool? hasDebtOnly,
    String? metode,
    bool clearMetode = false,
    DateTime? date,
    bool clearDate = false,
  }) {
    return SalesListState(
      paged: paged ?? this.paged,
      search: search ?? this.search,
      hasDebtOnly: hasDebtOnly ?? this.hasDebtOnly,
      metode: clearMetode ? null : (metode ?? this.metode),
      date: clearDate ? null : (date ?? this.date),
    );
  }
}

class SalesListNotifier extends Notifier<SalesListState> {
  int _seq = 0;

  @override
  SalesListState build() {
    Future.microtask(loadInitial);
    return const SalesListState();
  }

  Future<void> loadInitial() => _fetch(page: 1, append: false);

  Future<void> loadMore() async {
    if (state.paged.isLoading ||
        state.paged.isLoadingMore ||
        !state.paged.hasMore) {
      return;
    }
    await _fetch(page: state.paged.page + 1, append: true);
  }

  Future<void> setSearch(String search) {
    state = state.copyWith(search: search);
    return loadInitial();
  }

  Future<void> setHasDebtOnly(bool hasDebtOnly) {
    state = state.copyWith(hasDebtOnly: hasDebtOnly);
    return loadInitial();
  }

  Future<void> setMetode(String? metode) {
    state = (metode == null || metode.isEmpty)
        ? state.copyWith(clearMetode: true)
        : state.copyWith(metode: metode);
    return loadInitial();
  }

  Future<void> setDate(DateTime? date) {
    state = date == null
        ? state.copyWith(clearDate: true)
        : state.copyWith(date: date);
    return loadInitial();
  }

  Future<void> _fetch({required int page, required bool append}) async {
    final token = ++_seq;
    state = state.copyWith(
      paged: state.paged.copyWith(
        isLoading: !append,
        isLoadingMore: append,
        clearError: true,
      ),
    );

    try {
      final PaginatedResult<TransactionRow> res = await ref
          .read(transactionsRepositoryProvider)
          .fetchTransactions(
            search: state.search,
            hasDebtOnly: state.hasDebtOnly,
            metode: state.metode,
            date: state.date,
            page: page,
          );
      if (token != _seq) return;

      state = state.copyWith(
        paged: PagedState<TransactionRow>(
          items: append ? [...state.paged.items, ...res.items] : res.items,
          page: res.currentPage,
          hasMore: res.hasMore,
          total: res.total,
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    } on ApiException catch (e) {
      if (token != _seq) return;
      state = state.copyWith(
        paged: state.paged.copyWith(
          isLoading: false,
          isLoadingMore: false,
          error: e.message,
        ),
      );
    }
  }
}

final salesListProvider = NotifierProvider<SalesListNotifier, SalesListState>(
  SalesListNotifier.new,
);

class ReturnsListState {
  const ReturnsListState({
    this.paged = const PagedState<ReturnRow>(),
    this.search = '',
    this.date,
  });

  final PagedState<ReturnRow> paged;
  final String search;
  final DateTime? date;

  ReturnsListState copyWith({
    PagedState<ReturnRow>? paged,
    String? search,
    DateTime? date,
    bool clearDate = false,
  }) {
    return ReturnsListState(
      paged: paged ?? this.paged,
      search: search ?? this.search,
      date: clearDate ? null : (date ?? this.date),
    );
  }
}

class ReturnsListNotifier extends Notifier<ReturnsListState> {
  int _seq = 0;

  @override
  ReturnsListState build() {
    Future.microtask(loadInitial);
    return const ReturnsListState();
  }

  Future<void> loadInitial() => _fetch(page: 1, append: false);

  Future<void> loadMore() async {
    if (state.paged.isLoading ||
        state.paged.isLoadingMore ||
        !state.paged.hasMore) {
      return;
    }
    await _fetch(page: state.paged.page + 1, append: true);
  }

  Future<void> setSearch(String search) {
    state = state.copyWith(search: search);
    return loadInitial();
  }

  Future<void> setDate(DateTime? date) {
    state = date == null
        ? state.copyWith(clearDate: true)
        : state.copyWith(date: date);
    return loadInitial();
  }

  Future<void> _fetch({required int page, required bool append}) async {
    final token = ++_seq;
    state = state.copyWith(
      paged: state.paged.copyWith(
        isLoading: !append,
        isLoadingMore: append,
        clearError: true,
      ),
    );

    try {
      final res = await ref.read(transactionsRepositoryProvider).fetchReturns(
            search: state.search,
            date: state.date,
            page: page,
          );
      if (token != _seq) return;

      state = state.copyWith(
        paged: PagedState<ReturnRow>(
          items: append ? [...state.paged.items, ...res.items] : res.items,
          page: res.currentPage,
          hasMore: res.hasMore,
          total: res.total,
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    } on ApiException catch (e) {
      if (token != _seq) return;
      state = state.copyWith(
        paged: state.paged.copyWith(
          isLoading: false,
          isLoadingMore: false,
          error: e.message,
        ),
      );
    }
  }
}

final returnsListProvider =
    NotifierProvider<ReturnsListNotifier, ReturnsListState>(
  ReturnsListNotifier.new,
);

class AuditLogListState {
  const AuditLogListState({
    this.paged = const PagedState<AuditLogEntry>(),
    this.search = '',
    this.action,
    this.entityType,
    this.date,
  });

  final PagedState<AuditLogEntry> paged;
  final String search;
  final String? action;
  final String? entityType;
  final DateTime? date;

  AuditLogListState copyWith({
    PagedState<AuditLogEntry>? paged,
    String? search,
    String? action,
    bool clearAction = false,
    String? entityType,
    bool clearEntityType = false,
    DateTime? date,
    bool clearDate = false,
  }) {
    return AuditLogListState(
      paged: paged ?? this.paged,
      search: search ?? this.search,
      action: clearAction ? null : (action ?? this.action),
      entityType: clearEntityType ? null : (entityType ?? this.entityType),
      date: clearDate ? null : (date ?? this.date),
    );
  }
}

class AuditLogListNotifier extends Notifier<AuditLogListState> {
  int _seq = 0;

  @override
  AuditLogListState build() {
    Future.microtask(loadInitial);
    return const AuditLogListState();
  }

  Future<void> loadInitial() => _fetch(page: 1, append: false);

  Future<void> loadMore() async {
    if (state.paged.isLoading ||
        state.paged.isLoadingMore ||
        !state.paged.hasMore) {
      return;
    }
    await _fetch(page: state.paged.page + 1, append: true);
  }

  Future<void> setSearch(String search) {
    state = state.copyWith(search: search);
    return loadInitial();
  }

  Future<void> setAction(String? action) {
    state = (action == null || action.isEmpty)
        ? state.copyWith(clearAction: true)
        : state.copyWith(action: action);
    return loadInitial();
  }

  Future<void> setEntityType(String? entityType) {
    state = (entityType == null || entityType.isEmpty)
        ? state.copyWith(clearEntityType: true)
        : state.copyWith(entityType: entityType);
    return loadInitial();
  }

  Future<void> setDate(DateTime? date) {
    state = date == null
        ? state.copyWith(clearDate: true)
        : state.copyWith(date: date);
    return loadInitial();
  }

  Future<void> _fetch({required int page, required bool append}) async {
    final token = ++_seq;
    state = state.copyWith(
      paged: state.paged.copyWith(
        isLoading: !append,
        isLoadingMore: append,
        clearError: true,
      ),
    );

    try {
      final res =
          await ref.read(transactionsRepositoryProvider).fetchAuditLogs(
                search: state.search,
                action: state.action,
                entityType: state.entityType,
                startDate: state.date,
                endDate: state.date,
                page: page,
              );
      if (token != _seq) return;

      state = state.copyWith(
        paged: PagedState<AuditLogEntry>(
          items: append ? [...state.paged.items, ...res.items] : res.items,
          page: res.currentPage,
          hasMore: res.hasMore,
          total: res.total,
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    } on ApiException catch (e) {
      if (token != _seq) return;
      state = state.copyWith(
        paged: state.paged.copyWith(
          isLoading: false,
          isLoadingMore: false,
          error: e.message,
        ),
      );
    }
  }
}

final auditLogListProvider =
    NotifierProvider<AuditLogListNotifier, AuditLogListState>(
  AuditLogListNotifier.new,
);
