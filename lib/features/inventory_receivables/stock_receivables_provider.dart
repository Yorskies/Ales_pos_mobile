import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_repository.dart';
import 'package:mobile_pos/features/transactions/transactions_provider.dart';

final stockReceivablesRepositoryProvider = Provider<StockReceivablesRepository>(
  (ref) => StockReceivablesRepository(ref.watch(apiClientProvider)),
);

enum StockFilterMode { allAlerts, habis, menipis, allItems }

class StockListState {
  const StockListState({
    this.mode = StockFilterMode.allAlerts,
    this.query = '',
    this.alerts = const PagedState<StockAlertItem>(),
    this.allItems = const PagedState<InventoryItem>(),
  });

  final StockFilterMode mode;
  final String query;
  final PagedState<StockAlertItem> alerts;
  final PagedState<InventoryItem> allItems;

  bool get isCatalogMode => mode == StockFilterMode.allItems;

  StockListState copyWith({
    StockFilterMode? mode,
    String? query,
    PagedState<StockAlertItem>? alerts,
    PagedState<InventoryItem>? allItems,
  }) {
    return StockListState(
      mode: mode ?? this.mode,
      query: query ?? this.query,
      alerts: alerts ?? this.alerts,
      allItems: allItems ?? this.allItems,
    );
  }
}

class StockListNotifier extends Notifier<StockListState> {
  int _seq = 0;

  @override
  StockListState build() {
    Future.microtask(loadInitial);
    return const StockListState();
  }

  Future<void> setMode(StockFilterMode mode) {
    state = state.copyWith(mode: mode);
    return loadInitial();
  }

  Future<void> setQuery(String query) {
    state = state.copyWith(query: query);
    return loadInitial();
  }

  Future<void> loadInitial() => _fetch(page: 1, append: false);

  Future<void> loadMore() async {
    if (state.isCatalogMode) {
      if (state.allItems.isLoading ||
          state.allItems.isLoadingMore ||
          !state.allItems.hasMore) {
        return;
      }
      await _fetch(page: state.allItems.page + 1, append: true);
    } else {
      if (state.alerts.isLoading ||
          state.alerts.isLoadingMore ||
          !state.alerts.hasMore) {
        return;
      }
      await _fetch(page: state.alerts.page + 1, append: true);
    }
  }

  Future<void> _fetch({required int page, required bool append}) async {
    final token = ++_seq;
    final repo = ref.read(stockReceivablesRepositoryProvider);

    if (state.isCatalogMode) {
      state = state.copyWith(
        allItems: state.allItems.copyWith(
          isLoading: !append,
          isLoadingMore: append,
          clearError: true,
        ),
      );
      try {
        final res = await repo.searchItems(query: state.query, page: page);
        if (token != _seq) return;
        state = state.copyWith(
          allItems: PagedState<InventoryItem>(
            items: append ? [...state.allItems.items, ...res.items] : res.items,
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
          allItems: state.allItems.copyWith(
            isLoading: false,
            isLoadingMore: false,
            error: e.message,
          ),
        );
      }
      return;
    }

    final statusParam = switch (state.mode) {
      StockFilterMode.habis => 'habis',
      StockFilterMode.menipis => 'menipis',
      _ => 'all',
    };

    state = state.copyWith(
      alerts: state.alerts.copyWith(
        isLoading: !append,
        isLoadingMore: append,
        clearError: true,
      ),
    );
    try {
      final res = await repo.fetchStockAlerts(
        status: statusParam,
        query: state.query,
        page: page,
      );
      if (token != _seq) return;
      state = state.copyWith(
        alerts: PagedState<StockAlertItem>(
          items: append ? [...state.alerts.items, ...res.items] : res.items,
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
        alerts: state.alerts.copyWith(
          isLoading: false,
          isLoadingMore: false,
          error: e.message,
        ),
      );
    }
  }
}

final stockListProvider = NotifierProvider<StockListNotifier, StockListState>(
  StockListNotifier.new,
);

// ---------------------------------------------------------------------------
// PIUTANG & RIWAYAT CICILAN
// ---------------------------------------------------------------------------

final receivablesSummaryProvider = FutureProvider<ReceivablesSummary>((ref) {
  return ref
      .watch(stockReceivablesRepositoryProvider)
      .fetchReceivablesSummary();
});

class DebtorsListState {
  const DebtorsListState({
    this.query = '',
    this.umur,
    this.sortBy = 'SisaPiutang',
    this.agingSummary,
    this.paged = const PagedState<DebtorCustomer>(),
  });

  final String query;
  final String? umur;
  final String sortBy;
  final ReceivablesAgingSummary? agingSummary;
  final PagedState<DebtorCustomer> paged;

  DebtorsListState copyWith({
    String? query,
    String? umur,
    bool clearUmur = false,
    String? sortBy,
    ReceivablesAgingSummary? agingSummary,
    PagedState<DebtorCustomer>? paged,
  }) {
    return DebtorsListState(
      query: query ?? this.query,
      umur: clearUmur ? null : (umur ?? this.umur),
      sortBy: sortBy ?? this.sortBy,
      agingSummary: agingSummary ?? this.agingSummary,
      paged: paged ?? this.paged,
    );
  }
}

class DebtorsListNotifier extends Notifier<DebtorsListState> {
  int _seq = 0;

  @override
  DebtorsListState build() {
    Future.microtask(loadInitial);
    return const DebtorsListState();
  }

  Future<void> setQuery(String query) {
    state = state.copyWith(query: query);
    return loadInitial();
  }

  Future<void> setUmur(String? umur) {
    state = (umur == null || umur.isEmpty)
        ? state.copyWith(clearUmur: true)
        : state.copyWith(umur: umur);
    return loadInitial();
  }

  Future<void> setSortBy(String sortBy) {
    state = state.copyWith(sortBy: sortBy);
    return loadInitial();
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
      final res = await ref
          .read(stockReceivablesRepositoryProvider)
          .fetchReceivablesAging(
            query: state.query,
            umur: state.umur,
            sortBy: state.sortBy,
            page: page,
          );
      if (token != _seq) return;
      state = state.copyWith(
        agingSummary: res.summary,
        paged: PagedState<DebtorCustomer>(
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

final debtorsListProvider =
    NotifierProvider<DebtorsListNotifier, DebtorsListState>(
  DebtorsListNotifier.new,
);

class RepaymentsListState {
  const RepaymentsListState({
    this.query = '',
    this.paged = const PagedState<DebtRepaymentEntry>(),
  });

  final String query;
  final PagedState<DebtRepaymentEntry> paged;

  RepaymentsListState copyWith({
    String? query,
    PagedState<DebtRepaymentEntry>? paged,
  }) {
    return RepaymentsListState(
      query: query ?? this.query,
      paged: paged ?? this.paged,
    );
  }
}

class RepaymentsListNotifier extends Notifier<RepaymentsListState> {
  int _seq = 0;

  @override
  RepaymentsListState build() {
    Future.microtask(loadInitial);
    return const RepaymentsListState();
  }

  Future<void> setQuery(String query) {
    state = state.copyWith(query: query);
    return loadInitial();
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
      final res = await ref
          .read(stockReceivablesRepositoryProvider)
          .fetchRepaymentsHistory(query: state.query, page: page);
      if (token != _seq) return;
      state = state.copyWith(
        paged: PagedState<DebtRepaymentEntry>(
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

final repaymentsListProvider =
    NotifierProvider<RepaymentsListNotifier, RepaymentsListState>(
  RepaymentsListNotifier.new,
);

// ---------------------------------------------------------------------------
// PEMBELIAN / KULAKAN, SUPPLIER & LACAK PENJUALAN BARANG
// ---------------------------------------------------------------------------

class PurchasesListState {
  const PurchasesListState({
    this.query = '',
    this.dateFrom,
    this.dateTo,
    this.paged = const PagedState<PurchaseRecord>(),
  });

  final String query;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final PagedState<PurchaseRecord> paged;

  PurchasesListState copyWith({
    String? query,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool clearDates = false,
    PagedState<PurchaseRecord>? paged,
  }) {
    return PurchasesListState(
      query: query ?? this.query,
      dateFrom: clearDates ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDates ? null : (dateTo ?? this.dateTo),
      paged: paged ?? this.paged,
    );
  }
}

class PurchasesListNotifier extends Notifier<PurchasesListState> {
  int _seq = 0;

  @override
  PurchasesListState build() {
    Future.microtask(loadInitial);
    return const PurchasesListState();
  }

  Future<void> setQuery(String query) {
    state = state.copyWith(query: query);
    return loadInitial();
  }

  Future<void> setDateRange(DateTime? from, DateTime? to) {
    state = (from == null && to == null)
        ? state.copyWith(clearDates: true)
        : state.copyWith(dateFrom: from, dateTo: to);
    return loadInitial();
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
      final res = await ref
          .read(stockReceivablesRepositoryProvider)
          .fetchPurchases(
            query: state.query,
            dateFrom: state.dateFrom,
            dateTo: state.dateTo,
            page: page,
          );
      if (token != _seq) return;
      state = state.copyWith(
        paged: PagedState<PurchaseRecord>(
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

final purchasesListProvider =
    NotifierProvider<PurchasesListNotifier, PurchasesListState>(
  PurchasesListNotifier.new,
);

class SuppliersListState {
  const SuppliersListState({
    this.query = '',
    this.paged = const PagedState<SupplierItem>(),
  });

  final String query;
  final PagedState<SupplierItem> paged;

  SuppliersListState copyWith({
    String? query,
    PagedState<SupplierItem>? paged,
  }) {
    return SuppliersListState(
      query: query ?? this.query,
      paged: paged ?? this.paged,
    );
  }
}

class SuppliersListNotifier extends Notifier<SuppliersListState> {
  int _seq = 0;

  @override
  SuppliersListState build() {
    Future.microtask(loadInitial);
    return const SuppliersListState();
  }

  Future<void> setQuery(String query) {
    state = state.copyWith(query: query);
    return loadInitial();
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
      final res = await ref
          .read(stockReceivablesRepositoryProvider)
          .fetchSuppliers(query: state.query, page: page);
      if (token != _seq) return;
      state = state.copyWith(
        paged: PagedState<SupplierItem>(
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

final suppliersListProvider =
    NotifierProvider<SuppliersListNotifier, SuppliersListState>(
  SuppliersListNotifier.new,
);

final itemSalesTraceProvider = FutureProvider.autoDispose
    .family<List<ItemSaleTrace>, ({String itemId, int days})>((ref, args) {
  return ref
      .watch(stockReceivablesRepositoryProvider)
      .fetchSalesByItem(itemId: args.itemId, days: args.days);
});
