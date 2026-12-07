import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/core/widgets/kpi_card.dart';
import 'package:mobile_pos/core/widgets/sync_status_banner.dart';
import 'package:mobile_pos/features/analytics/analytics_models.dart';
import 'package:mobile_pos/features/daily_recap/daily_recap_screen.dart';
import 'package:mobile_pos/features/dashboard/dashboard_models.dart';
import 'package:mobile_pos/features/dashboard/dashboard_provider.dart';
import 'package:mobile_pos/features/transactions/transaction_detail_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenStockTab,
  });

  final VoidCallback onOpenStockTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final atlas = AtlasColors.of(context);
    final isRefreshing = dashboardAsync.isLoading && dashboardAsync.hasValue;

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: () =>
          ref.read(dashboardProvider.notifier).refresh(forceRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Header bergaya DashboardPage.jsx
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Ringkasan performa toko hari ini.',
                      style: TextStyle(
                        fontSize: 13,
                        color: atlas.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  AtlasBadge(
                    label: 'LIVE',
                    color: atlas.accentBlue,
                    mono: true,
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: isRefreshing
                        ? null
                        : () => ref
                            .read(dashboardProvider.notifier)
                            .refresh(forceRefresh: true),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Text(
                        isRefreshing ? 'Updating...' : 'Refresh',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isRefreshing
                              ? atlas.textMuted
                              : atlas.accentBlue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          dashboardAsync.when(
            skipLoadingOnReload: true,
            loading: () => _DashboardSkeleton(atlas: atlas),
            error: (err, _) => EmptyErrorView(
              title: 'Gagal Memuat Beranda',
              message: err.toString(),
              isError: true,
              onRetry: () => ref
                  .read(dashboardProvider.notifier)
                  .refresh(forceRefresh: true),
            ),
            data: (data) => _DashboardContent(
              data: data,
              onOpenStockTab: onOpenStockTab,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.data,
    required this.onOpenStockTab,
  });

  final DashboardData data;
  final VoidCallback onOpenStockTab;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final summary = data.summary;
    final finance = data.todayFinance;
    final stock = data.stockAlerts;

    String? salesSubtitle;
    if (summary.penyesuaianReturHariIni != 0) {
      final adj = summary.penyesuaianReturHariIni;
      salesSubtitle =
          'Termasuk retur ${adj > 0 ? '+' : ''}${formatRupiah(adj)}';
    } else if (finance != null && (finance.cashSales > 0 || finance.creditSales > 0)) {
      salesSubtitle = 'Tunai ${formatRupiah(finance.cashSales)}';
    }

    final profitValue = finance != null ? formatRupiah(finance.grossProfit) : '-';
    final profitSubtitle = finance != null
        ? 'Margin ${finance.grossMargin.toStringAsFixed(1)}%'
        : 'Audit harian tidak tersedia';
    final profitColor = finance == null
        ? atlas.textSecondary
        : (finance.grossProfit > 0
            ? atlas.success
            : (finance.grossProfit < 0 ? atlas.danger : atlas.textSecondary));

    final txSubtitle = finance != null && finance.creditSales > 0
        ? 'Kredit ${formatRupiah(finance.creditSales)}'
        : '${formatNumber(summary.totalPelanggan)} pelanggan terdaftar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.syncStatus != null) ...[
          SyncStatusBanner(status: data.syncStatus),
          const SizedBox(height: 14),
        ],

        // 2x2 KPI Grid
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KpiCard(
                title: 'Penjualan Hari Ini',
                value: formatRupiah(summary.totalPenjualanHariIni),
                icon: Icons.trending_up_rounded,
                subtitle: salesSubtitle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                title: 'Laba & Margin',
                value: profitValue,
                icon: Icons.account_balance_wallet_outlined,
                subtitle: profitSubtitle,
                subtitleColor: profitColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KpiCard(
                title: 'Transaksi Hari Ini',
                value: formatNumber(summary.totalTransaksiHariIni),
                icon: Icons.shopping_cart_outlined,
                subtitle: txSubtitle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                title: 'Piutang Tertunda',
                value: formatRupiah(summary.totalPiutangTertunda),
                icon: Icons.warning_amber_rounded,
                subtitle: summary.jumlahFakturTertunda > 0
                    ? '${formatNumber(summary.jumlahFakturTertunda)} pelanggan berhutang'
                    : 'Tidak ada piutang aktif',
                subtitleColor: summary.jumlahFakturTertunda > 0
                    ? atlas.warning
                    : atlas.success,
                onTap: onOpenStockTab,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),
        _PaymentMethodsTodayCard(
          methods: summary.perMetodeBayarHariIni,
          onOpenDailyRecap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const DailyRecapScreen(),
            ),
          ),
        ),

        if (stock != null) ...[
          const SizedBox(height: 14),
          _StockAlertSummaryCard(
            stock: stock,
            onTap: onOpenStockTab,
          ),
        ],

        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              '5 TRANSAKSI TERAKHIR',
              style: AppTheme.sectionLabel(atlas),
            ),
            const Spacer(),
            Text(
              'Tap nota untuk rincian',
              style: TextStyle(fontSize: 11, color: atlas.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),

        _RecentTransactionsCard(transactions: summary.recentTransactions),
      ],
    );
  }
}

class _PaymentMethodsTodayCard extends StatelessWidget {
  const _PaymentMethodsTodayCard({
    required this.methods,
    required this.onOpenDailyRecap,
  });

  final List<PaymentMethodStat> methods;
  final VoidCallback onOpenDailyRecap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);

    return InkWell(
      onTap: onOpenDailyRecap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: atlas.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: atlas.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_outlined,
                  size: 15,
                  color: atlas.accentBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'UANG PER METODE HARI INI',
                    style: AppTheme.sectionLabel(atlas),
                  ),
                ),
                Text(
                  'Rekap Harian',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: atlas.accentBlue,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: atlas.accentBlue,
                ),
              ],
            ),
            if (methods.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < methods.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: atlas.surfaceSubtle,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: atlas.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              methods[i].metode,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: atlas.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatRupiah(methods[i].jumlah),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: atlas.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              methods[i].jumlahPelunasan > 0
                                  ? '${methods[i].transaksi}n · ${methods[i].jumlahPelunasan}p'
                                  : '${methods[i].transaksi} nota',
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 9,
                                color: atlas.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ] else ...[
              const SizedBox(height: 6),
              Text(
                'Ketuk untuk lihat rincian kas, non-tunai, dan status tutup kasir.',
                style: TextStyle(fontSize: 11, color: atlas.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StockAlertSummaryCard extends StatelessWidget {
  const _StockAlertSummaryCard({
    required this.stock,
    required this.onTap,
  });

  final StockAlertSummary stock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final hasAlert = stock.total > 0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: atlas.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasAlert ? atlas.danger.withValues(alpha: 0.35) : atlas.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  hasAlert
                      ? Icons.inventory_2_outlined
                      : Icons.check_circle_outline,
                  size: 16,
                  color: hasAlert ? atlas.danger : atlas.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Perlu Restock',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: atlas.textPrimary,
                    ),
                  ),
                ),
                AtlasBadge(
                  label: 'HABIS ${stock.habis}',
                  color: atlas.danger,
                  mono: true,
                ),
                const SizedBox(width: 6),
                AtlasBadge(
                  label: 'MENIPIS ${stock.menipis}',
                  color: atlas.warning,
                  mono: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hasAlert
                        ? 'Barang terjual ${stock.windowDays} hari terakhir yang habis/menipis.'
                        : 'Stok aman — tidak ada barang laku yang habis atau menipis.',
                    style: TextStyle(
                      fontSize: 11,
                      color: hasAlert ? atlas.textSecondary : atlas.success,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: atlas.accentBlue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentTransactionsCard extends StatelessWidget {
  const _RecentTransactionsCard({required this.transactions});

  final List<RecentTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);

    if (transactions.isEmpty) {
      return const EmptyErrorView(
        message: 'Belum ada transaksi tercatat.',
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: atlas.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: atlas.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: transactions.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: atlas.borderSubtle),
        itemBuilder: (context, index) {
          final trx = transactions[index];
          final badgeColor = trx.isTunai ? atlas.success : atlas.warning;
          final badgeLabel = trx.lunas
              ? '${trx.tipe.toUpperCase()} · LUNAS'
              : trx.tipe.toUpperCase();

          return InkWell(
            onTap: trx.id.isEmpty
                ? null
                : () => showTransactionDetailSheet(
                      context,
                      transactionId: trx.id,
                    ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trx.noBukti,
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: atlas.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trx.namaPelanggan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: atlas.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        formatRupiah(trx.nominal),
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: atlas.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      AtlasBadge(
                        label: badgeLabel,
                        color: badgeColor,
                        mono: true,
                      ),
                      if (trx.metode.toLowerCase() != 'tunai') ...[
                        const SizedBox(width: 6),
                        AtlasBadge(
                          label: trx.metode.toUpperCase(),
                          color: atlas.accentBlue,
                          mono: true,
                        ),
                      ],
                      const SizedBox(width: 8),
                      Text(
                        '@${trx.kasir}',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 11,
                          color: atlas.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.schedule_outlined,
                        size: 12,
                        color: atlas.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatTimeShort(trx.waktu),
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 11,
                          color: atlas.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton({required this.atlas});

  final AtlasColors atlas;

  @override
  Widget build(BuildContext context) {
    Widget box(double height) => Container(
          height: height,
          decoration: BoxDecoration(
            color: atlas.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: atlas.border),
          ),
        );

    return Column(
      children: [
        box(56),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: box(96)),
            const SizedBox(width: 10),
            Expanded(child: box(96)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: box(96)),
            const SizedBox(width: 10),
            Expanded(child: box(96)),
          ],
        ),
        const SizedBox(height: 14),
        box(76),
        const SizedBox(height: 14),
        box(220),
      ],
    );
  }
}
