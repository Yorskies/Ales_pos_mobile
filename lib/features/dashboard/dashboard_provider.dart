import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/dashboard/dashboard_models.dart';
import 'package:mobile_pos/features/dashboard/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(apiClientProvider)),
);

class DashboardNotifier extends AsyncNotifier<DashboardData> {
  @override
  Future<DashboardData> build() {
    return ref.read(dashboardRepositoryProvider).fetchDashboard();
  }

  Future<void> refresh({bool forceRefresh = true}) async {
    if (!state.hasValue) {
      state = const AsyncLoading();
    }
    state = await AsyncValue.guard(
      () => ref
          .read(dashboardRepositoryProvider)
          .fetchDashboard(forceRefresh: forceRefresh),
    );
  }
}

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardData>(
  DashboardNotifier.new,
);
