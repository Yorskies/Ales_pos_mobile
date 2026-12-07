import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/utils/period_filter.dart';
import 'package:mobile_pos/features/analytics/analytics_models.dart';
import 'package:mobile_pos/features/analytics/analytics_repository.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => AnalyticsRepository(ref.watch(apiClientProvider)),
);

class AnalyticsQueryState {
  const AnalyticsQueryState({
    this.filter = const PeriodFilter(preset: PeriodPreset.days7),
    this.refreshTick = 0,
  });

  final PeriodFilter filter;
  final int refreshTick;

  bool get forceRefresh => refreshTick > 0;
}

class AnalyticsQueryNotifier extends Notifier<AnalyticsQueryState> {
  @override
  AnalyticsQueryState build() => const AnalyticsQueryState();

  void setFilter(PeriodFilter filter) {
    state = AnalyticsQueryState(filter: filter, refreshTick: 0);
  }

  void triggerRefresh() {
    state = AnalyticsQueryState(
      filter: state.filter,
      refreshTick: state.refreshTick + 1,
    );
  }
}

final analyticsQueryProvider =
    NotifierProvider<AnalyticsQueryNotifier, AnalyticsQueryState>(
  AnalyticsQueryNotifier.new,
);

final financialAnalyticsProvider =
    FutureProvider<FinancialAnalyticsData>((ref) {
  final q = ref.watch(analyticsQueryProvider);
  return ref
      .watch(analyticsRepositoryProvider)
      .fetchFinancial(q.filter, refresh: q.forceRefresh);
});

final productAnalyticsProvider = FutureProvider<ProductAnalyticsData>((ref) {
  final q = ref.watch(analyticsQueryProvider);
  return ref
      .watch(analyticsRepositoryProvider)
      .fetchProducts(q.filter, refresh: q.forceRefresh);
});

final cashierPeakAnalyticsProvider = FutureProvider<CashierAndPeakData>((ref) {
  final q = ref.watch(analyticsQueryProvider);
  return ref
      .watch(analyticsRepositoryProvider)
      .fetchCashierAndPeak(q.filter, refresh: q.forceRefresh);
});

final customerAnalyticsProvider = FutureProvider<CustomerAnalyticsData>((ref) {
  final q = ref.watch(analyticsQueryProvider);
  return ref
      .watch(analyticsRepositoryProvider)
      .fetchCustomers(q.filter, refresh: q.forceRefresh);
});
