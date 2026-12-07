import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/utils/period_filter.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/core/widgets/kpi_card.dart';
import 'package:mobile_pos/features/analytics/analytics_models.dart';
import 'package:mobile_pos/features/analytics/analytics_provider.dart';
import 'package:mobile_pos/features/daily_recap/daily_recap_screen.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _subTab = 0;

  Future<void> _pickCustomRange(PeriodFilter current) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: current.startDate != null && current.endDate != null
          ? DateTimeRange(start: current.startDate!, end: current.endDate!)
          : DateTimeRange(
              start: now.subtract(const Duration(days: 6)),
              end: now,
            ),
    );
    if (picked != null) {
      ref.read(analyticsQueryProvider.notifier).setFilter(
            PeriodFilter(
              preset: PeriodPreset.custom,
              startDate: picked.start,
              endDate: picked.end,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(analyticsQueryProvider);
    final filter = query.filter;
    final atlas = AtlasColors.of(context);

    const presets = [
      (PeriodPreset.today, 'Hari Ini'),
      (PeriodPreset.days7, '7 Hari'),
      (PeriodPreset.days30, '30 Hari'),
      (PeriodPreset.thisMonth, 'Bulan Ini'),
      (PeriodPreset.thisYear, 'Tahun Ini'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Analitik',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DailyRecapScreen(),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: atlas.accentBlue.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: atlas.accentBlue.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'Rekap Harian',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: atlas.accentBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => ref
                        .read(analyticsQueryProvider.notifier)
                        .triggerRefresh(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Text(
                        'Refresh',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: atlas.accentBlue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Filter Global Periode
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final item in presets) ...[
                      _PeriodChip(
                        label: item.$2,
                        selected: filter.preset == item.$1,
                        onTap: () => ref
                            .read(analyticsQueryProvider.notifier)
                            .setFilter(PeriodFilter(preset: item.$1)),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _PeriodChip(
                      icon: Icons.date_range_outlined,
                      label: filter.preset == PeriodPreset.custom
                          ? filter.label
                          : 'Kustom',
                      selected: filter.preset == PeriodPreset.custom,
                      onTap: () => _pickCustomRange(filter),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // 4 Sub-Tab Analitik
              _SubTabBar(
                selectedIndex: _subTab,
                labels: const ['Finansial', 'Produk', 'Kasir & Jam', 'Pelanggan'],
                onSelected: (index) => setState(() => _subTab = index),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch (_subTab) {
            0 => const _FinancialTab(),
            1 => const _ProductsTab(),
            2 => const _CashierPeakTab(),
            _ => const _CustomerTab(),
          },
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final fg = selected ? atlas.accentBlue : atlas.textSecondary;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? atlas.accentBlue.withValues(alpha: 0.14)
              : atlas.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? atlas.accentBlue.withValues(alpha: 0.45)
                : atlas.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTabBar extends StatelessWidget {
  const _SubTabBar({
    required this.selectedIndex,
    required this.labels,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<String> labels;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: atlas.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: atlas.border),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(7),
              onTap: () => onSelected(i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active
                      ? atlas.accentBlue.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: active
                      ? Border.all(
                          color: atlas.accentBlue.withValues(alpha: 0.4),
                        )
                      : null,
                ),
                child: Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? atlas.accentBlue : atlas.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 1: FINANSIAL
// ---------------------------------------------------------------------------

class _FinancialTab extends ConsumerStatefulWidget {
  const _FinancialTab();

  @override
  ConsumerState<_FinancialTab> createState() => _FinancialTabState();
}

class _FinancialTabState extends ConsumerState<_FinancialTab> {
  bool _barMode = false;

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(financialAnalyticsProvider);
    final atlas = AtlasColors.of(context);

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: () async {
        ref.read(analyticsQueryProvider.notifier).triggerRefresh();
        await ref.read(financialAnalyticsProvider.future);
      },
      child: asyncData.when(
        loading: () => Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: atlas.accentBlue,
          ),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EmptyErrorView(
              title: 'Gagal Memuat Analitik Finansial',
              message: err.toString(),
              isError: true,
              onRetry: () => ref.invalidate(financialAnalyticsProvider),
            ),
          ],
        ),
        data: (data) {
          final f = data.audit;
          final profitColor = f.grossProfit > 0
              ? atlas.success
              : (f.grossProfit < 0 ? atlas.danger : atlas.textSecondary);

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              // 2x3 KPI Grid
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'Pendapatan Kotor',
                      value: formatRupiah(f.grossRevenue),
                      subtitle: '${formatNumber(f.totalTransactions)} nota',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiCard(
                      title: 'Laba Kotor',
                      value: formatRupiah(f.grossProfit),
                      subtitle: 'Margin ${f.grossMargin.toStringAsFixed(1)}%',
                      subtitleColor: profitColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'HPP / Modal',
                      value: formatRupiah(f.cogs),
                      subtitle: 'Rata-rata ${formatRupiah(f.avgTransactionValue)}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiCard(
                      title: 'Pelunasan Masuk',
                      value: formatRupiah(f.debtRepaymentsReceived),
                      subtitle:
                          '${formatNumber(f.totalItemTypes)} SKU · ${formatNumber(f.totalPhysicalStock.round())} unit',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              // Grafik Tren Omset vs Laba
              _AtlasSectionCard(
                title: 'TREN OMSET VS LABA',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniToggle(
                      label: 'Garis',
                      active: !_barMode,
                      onTap: () => setState(() => _barMode = false),
                    ),
                    const SizedBox(width: 4),
                    _MiniToggle(
                      label: 'Batang',
                      active: _barMode,
                      onTap: () => setState(() => _barMode = true),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _LegendDot(color: atlas.accentBlue, label: 'Omset'),
                        const SizedBox(width: 14),
                        _LegendDot(color: atlas.success, label: 'Laba'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (data.trend.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          'Belum ada transaksi pada periode ini.',
                          style: TextStyle(
                            fontSize: 12,
                            color: atlas.textSecondary,
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 210,
                        child: _barMode
                            ? _SalesTrendBarChart(points: data.trend)
                            : _SalesTrendLineChart(points: data.trend),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 14),
              // Donut Kas vs Piutang + Metode Bayar
              _AtlasSectionCard(
                title: 'TUNAI VS PIUTANG & METODE BAYAR',
                child: Column(
                  children: [
                    _CashCreditDonut(
                      cashSales: f.cashSales,
                      creditSales: f.creditSales,
                    ),
                    if (f.byPaymentMethod.isNotEmpty) ...[
                      Divider(height: 24, color: atlas.borderSubtle),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'UANG DITERIMA PER METODE',
                          style: AppTheme.sectionLabel(atlas),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final m in f.byPaymentMethod)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.jumlahPelunasan > 0
                                          ? '${m.metode} (${m.transaksi} nota · ${m.jumlahPelunasan} pelunasan)'
                                          : '${m.metode} (${m.transaksi} nota)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: atlas.textSecondary,
                                      ),
                                    ),
                                    if (m.pelunasan > 0)
                                      Text(
                                        'Penjualan ${formatRupiah(m.penjualan)} · Pelunasan ${formatRupiah(m.pelunasan)}',
                                        style: AppTheme.monoStyle.copyWith(
                                          fontSize: 10,
                                          color: atlas.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatRupiah(m.jumlah),
                                style: AppTheme.monoStyle.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: atlas.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SalesTrendLineChart extends StatelessWidget {
  const _SalesTrendLineChart({required this.points});

  final List<SalesTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    var maxVal = 0.0;
    var minVal = 0.0;
    for (final p in points) {
      maxVal = math.max(maxVal, math.max(p.revenue, p.profit));
      minVal = math.min(minVal, math.min(p.revenue, p.profit));
    }
    final maxY = maxVal <= 0 ? 100000.0 : maxVal * 1.15;
    final minY = minVal < 0 ? minVal * 1.15 : 0.0;
    final step = math.max(1, (points.length / 5).ceil());

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: atlas.borderSubtle,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (v, meta) {
                if (v == meta.max || v == meta.min) {
                  return const SizedBox.shrink();
                }
                return Text(
                  formatCompactRupiah(v),
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 9,
                    color: atlas.textMuted,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= points.length || idx % step != 0) {
                  return const SizedBox.shrink();
                }
                final raw = points[idx].label;
                final label = raw.length >= 10 ? raw.substring(5, 10) : raw;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 9,
                      color: atlas.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => atlas.surface,
            tooltipBorder: BorderSide(color: atlas.border),
            getTooltipItems: (spots) {
              return spots.map((spot) {
                final isRev = spot.barIndex == 0;
                final pt = points[spot.x.toInt()];
                return LineTooltipItem(
                  '${isRev ? '${pt.label}\nOmset' : 'Laba'}: ${formatRupiah(spot.y)}',
                  AppTheme.monoStyle.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isRev ? atlas.accentBlue : atlas.success,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < points.length; i++)
                FlSpot(i.toDouble(), points[i].revenue),
            ],
            isCurved: points.length > 2,
            preventCurveOverShooting: true,
            color: atlas.accentBlue,
            barWidth: 2.2,
            dotData: FlDotData(show: points.length <= 12),
            belowBarData: BarAreaData(
              show: true,
              color: atlas.accentBlue.withValues(alpha: 0.12),
            ),
          ),
          LineChartBarData(
            spots: [
              for (var i = 0; i < points.length; i++)
                FlSpot(i.toDouble(), points[i].profit),
            ],
            isCurved: points.length > 2,
            preventCurveOverShooting: true,
            color: atlas.success,
            barWidth: 2,
            dotData: FlDotData(show: points.length <= 12),
          ),
        ],
      ),
    );
  }
}

class _SalesTrendBarChart extends StatelessWidget {
  const _SalesTrendBarChart({required this.points});

  final List<SalesTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    var maxVal = 0.0;
    for (final p in points) {
      maxVal = math.max(maxVal, math.max(p.revenue, p.profit));
    }
    final maxY = maxVal <= 0 ? 100000.0 : maxVal * 1.15;
    final step = math.max(1, (points.length / 5).ceil());
    final rodWidth = points.length > 16 ? 4.0 : 7.0;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: atlas.borderSubtle,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (v, meta) {
                if (v == meta.max) return const SizedBox.shrink();
                return Text(
                  formatCompactRupiah(v),
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 9,
                    color: atlas.textMuted,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= points.length || idx % step != 0) {
                  return const SizedBox.shrink();
                }
                final raw = points[idx].label;
                final label = raw.length >= 10 ? raw.substring(5, 10) : raw;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 9,
                      color: atlas.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => atlas.surface,
            tooltipBorder: BorderSide(color: atlas.border),
            getTooltipItem: (group, groupIdx, rod, rodIdx) {
              final pt = points[group.x];
              return BarTooltipItem(
                '${pt.label}\nOmset: ${formatRupiah(pt.revenue)}\nLaba: ${formatRupiah(pt.profit)}',
                AppTheme.monoStyle.copyWith(
                  fontSize: 10,
                  color: atlas.textPrimary,
                ),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 2,
              barRods: [
                BarChartRodData(
                  toY: math.max(0, points[i].revenue),
                  width: rodWidth,
                  color: atlas.accentBlue,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(3),
                  ),
                ),
                BarChartRodData(
                  toY: math.max(0, points[i].profit),
                  width: rodWidth,
                  color: atlas.success,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(3),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CashCreditDonut extends StatelessWidget {
  const _CashCreditDonut({
    required this.cashSales,
    required this.creditSales,
  });

  final double cashSales;
  final double creditSales;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final total = cashSales + creditSales;
    final cashPct = total > 0 ? (cashSales / total) * 100 : 0.0;
    final creditPct = total > 0 ? (creditSales / total) * 100 : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 112,
          height: 112,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 30,
              sectionsSpace: 2,
              sections: total <= 0
                  ? [
                      PieChartSectionData(
                        value: 1,
                        color: atlas.border,
                        radius: 20,
                        showTitle: false,
                      ),
                    ]
                  : [
                      PieChartSectionData(
                        value: cashSales,
                        color: atlas.success,
                        radius: 22,
                        showTitle: false,
                      ),
                      PieChartSectionData(
                        value: creditSales,
                        color: atlas.warning,
                        radius: 22,
                        showTitle: false,
                      ),
                    ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DonutLegendRow(
                color: atlas.success,
                label: 'Tunai (${cashPct.toStringAsFixed(1)}%)',
                value: formatRupiah(cashSales),
              ),
              const SizedBox(height: 10),
              _DonutLegendRow(
                color: atlas.warning,
                label: 'Piutang (${creditPct.toStringAsFixed(1)}%)',
                value: formatRupiah(creditSales),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutLegendRow extends StatelessWidget {
  const _DonutLegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: atlas.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Text(
            value,
            style: AppTheme.monoStyle.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: atlas.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 2: PRODUK & KATEGORI
// ---------------------------------------------------------------------------

class _ProductsTab extends ConsumerStatefulWidget {
  const _ProductsTab();

  @override
  ConsumerState<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends ConsumerState<_ProductsTab> {
  int _rankMode = 0;

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(productAnalyticsProvider);
    final atlas = AtlasColors.of(context);

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: () async {
        ref.read(analyticsQueryProvider.notifier).triggerRefresh();
        await ref.read(productAnalyticsProvider.future);
      },
      child: asyncData.when(
        loading: () => Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: atlas.accentBlue,
          ),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EmptyErrorView(
              title: 'Gagal Memuat Analitik Produk',
              message: err.toString(),
              isError: true,
              onRetry: () => ref.invalidate(productAnalyticsProvider),
            ),
          ],
        ),
        data: (data) {
          final list = switch (_rankMode) {
            0 => data.topByQty,
            1 => data.topByRevenue,
            2 => data.topByProfit,
            _ => data.worstByQty,
          };

          const modes = ['Qty', 'Omset', 'Laba', 'Slow'];

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              _AtlasSectionCard(
                title: 'PERINGKAT PRODUK',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < modes.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      _MiniToggle(
                        label: modes[i],
                        active: _rankMode == i,
                        onTap: () => setState(() => _rankMode = i),
                      ),
                    ],
                  ],
                ),
                child: list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'Belum ada data penjualan produk.',
                            style: TextStyle(
                              fontSize: 12,
                              color: atlas.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: list.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 16, color: atlas.borderSubtle),
                        itemBuilder: (context, index) {
                          final item = list[index];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: atlas.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: atlas.border),
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: AppTheme.monoStyle.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: atlas.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.namaItem,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: atlas.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${item.categoryName} · ${formatMultiUnitQty(item.totalQty, item.units)}',
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 11,
                                        color: atlas.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatRupiah(item.totalRevenue),
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: atlas.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '+${formatRupiah(item.totalProfit)}',
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: item.totalProfit >= 0
                                          ? atlas.success
                                          : atlas.danger,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),
              _AtlasSectionCard(
                title: 'KONTRIBUSI KATEGORI',
                child: data.categories.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'Belum ada data kategori.',
                            style: TextStyle(
                              fontSize: 12,
                              color: atlas.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (final cat in data.categories)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${cat.categoryName} (${cat.totalProducts} SKU)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: atlas.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${cat.revenueSharePct.toStringAsFixed(1)}%',
                                        style: AppTheme.monoStyle.copyWith(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: atlas.accentBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: (cat.revenueSharePct / 100)
                                          .clamp(0.0, 1.0),
                                      minHeight: 6,
                                      backgroundColor: atlas.borderSubtle,
                                      color: atlas.accentBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Omset ${formatRupiah(cat.totalRevenue)} · Laba ${formatRupiah(cat.totalProfit)}',
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 10,
                                      color: atlas.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 3: KASIR & JAM SIBUK
// ---------------------------------------------------------------------------

class _CashierPeakTab extends ConsumerWidget {
  const _CashierPeakTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(cashierPeakAnalyticsProvider);
    final atlas = AtlasColors.of(context);

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: () async {
        ref.read(analyticsQueryProvider.notifier).triggerRefresh();
        await ref.read(cashierPeakAnalyticsProvider.future);
      },
      child: asyncData.when(
        loading: () => Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: atlas.accentBlue,
          ),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EmptyErrorView(
              title: 'Gagal Memuat Performa Kasir',
              message: err.toString(),
              isError: true,
              onRetry: () => ref.invalidate(cashierPeakAnalyticsProvider),
            ),
          ],
        ),
        data: (data) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: KpiCard(
                    title: 'Jam Tersibuk',
                    value: data.busiestHourLabel,
                    icon: Icons.schedule_outlined,
                    subtitle: '${formatNumber(data.busiestHourTx)} transaksi',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KpiCard(
                    title: 'Hari Tersibuk',
                    value: data.busiestDayLabel,
                    icon: Icons.calendar_today_outlined,
                    subtitle: '${formatNumber(data.busiestDayTx)} transaksi',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _AtlasSectionCard(
              title: 'PRODUKTIVITAS KASIR',
              child: data.cashiers.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'Belum ada data kasir pada periode ini.',
                          style: TextStyle(
                            fontSize: 12,
                            color: atlas.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (final c in data.cashiers)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '@${c.cashierName}',
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: atlas.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      formatRupiah(c.totalRevenue),
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: atlas.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value:
                                        (c.revenueSharePct / 100).clamp(0, 1),
                                    minHeight: 5,
                                    backgroundColor: atlas.borderSubtle,
                                    color: atlas.accentBlue,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${c.totalTransactions} nota (${c.cashTransactions} tunai · ${c.creditTransactions} kredit) · Rata-rata ${formatRupiah(c.avgBasketSize)}',
                                  style: AppTheme.monoStyle.copyWith(
                                    fontSize: 10,
                                    color: atlas.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            _AtlasSectionCard(
              title: 'DISTRIBUSI JAM BELANJA (00–23)',
              child: SizedBox(
                height: 170,
                child: _PeakBarChart(
                  labels: data.hourly
                      .map((h) => h.hour.toString().padLeft(2, '0'))
                      .toList(),
                  values: data.hourly
                      .map((h) => h.transactions.toDouble())
                      .toList(),
                  labelStep: 4,
                  color: atlas.accentBlue,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _AtlasSectionCard(
              title: 'DISTRIBUSI HARI BELANJA',
              child: SizedBox(
                height: 170,
                child: _PeakBarChart(
                  labels: data.daily
                      .map(
                        (d) => d.dayName.length >= 3
                            ? d.dayName.substring(0, 3)
                            : d.dayName,
                      )
                      .toList(),
                  values:
                      data.daily.map((d) => d.transactions.toDouble()).toList(),
                  labelStep: 1,
                  color: atlas.success,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeakBarChart extends StatelessWidget {
  const _PeakBarChart({
    required this.labels,
    required this.values,
    required this.labelStep,
    required this.color,
  });

  final List<String> labels;
  final List<double> values;
  final int labelStep;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    if (values.isEmpty) {
      return Center(
        child: Text(
          'Belum ada data.',
          style: TextStyle(fontSize: 12, color: atlas.textSecondary),
        ),
      );
    }

    final maxVal = values.fold<double>(0, math.max);
    final maxY = maxVal <= 0 ? 5.0 : maxVal * 1.2;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: atlas.borderSubtle, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, meta) {
                if (v == meta.max) return const SizedBox.shrink();
                return Text(
                  v.toInt().toString(),
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 9,
                    color: atlas.textMuted,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= labels.length || idx % labelStep != 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    labels[idx],
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 9,
                      color: atlas.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => atlas.surface,
            tooltipBorder: BorderSide(color: atlas.border),
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              '${labels[group.x]}: ${rod.toY.toInt()} nota',
              AppTheme.monoStyle.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  width: values.length > 12 ? 7 : 16,
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(3),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 4: PELANGGAN & REBUY
// ---------------------------------------------------------------------------

class _CustomerTab extends ConsumerStatefulWidget {
  const _CustomerTab();

  @override
  ConsumerState<_CustomerTab> createState() => _CustomerTabState();
}

class _CustomerTabState extends ConsumerState<_CustomerTab> {
  bool _showRepeat = false;

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(customerAnalyticsProvider);
    final atlas = AtlasColors.of(context);

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: () async {
        ref.read(analyticsQueryProvider.notifier).triggerRefresh();
        await ref.read(customerAnalyticsProvider.future);
      },
      child: asyncData.when(
        loading: () => Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: atlas.accentBlue,
          ),
        ),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EmptyErrorView(
              title: 'Gagal Memuat Analitik Pelanggan',
              message: err.toString(),
              isError: true,
              onRetry: () => ref.invalidate(customerAnalyticsProvider),
            ),
          ],
        ),
        data: (data) {
          final list = _showRepeat ? data.topRepeatBuyers : data.topSpenders;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'Rebuy Rate',
                      value: '${data.repeatRatePct.toStringAsFixed(1)}%',
                      subtitle:
                          '${data.repeatCustomers} dari ${data.totalActiveCustomers} member',
                      subtitleColor: atlas.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiCard(
                      title: 'Member vs Umum',
                      value: formatRupiah(data.totalMemberRevenue),
                      subtitle:
                          'Umum ${formatRupiah(data.umumRevenue)} (${data.umumTransactions}x)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _AtlasSectionCard(
                title: 'PELANGGAN TERATAS',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniToggle(
                      label: 'Belanja',
                      active: !_showRepeat,
                      onTap: () => setState(() => _showRepeat = false),
                    ),
                    const SizedBox(width: 4),
                    _MiniToggle(
                      label: 'Frekuensi',
                      active: _showRepeat,
                      onTap: () => setState(() => _showRepeat = true),
                    ),
                  ],
                ),
                child: list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'Belum ada data pelanggan pada periode ini.',
                            style: TextStyle(
                              fontSize: 12,
                              color: atlas.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: list.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 16, color: atlas.borderSubtle),
                        itemBuilder: (context, index) {
                          final c = list[index];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: atlas.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${c.transactionCount}x transaksi${c.phone.isNotEmpty ? ' · ${c.phone}' : ''}',
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 11,
                                        color: atlas.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatRupiah(c.totalSpent),
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: atlas.textPrimary,
                                    ),
                                  ),
                                  if (c.currentDebt > 0)
                                    Text(
                                      'Utang ${formatRupiah(c.currentDebt)}',
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: atlas.warning,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SHARED SECTION CARD & MICRO-CONTROLS
// ---------------------------------------------------------------------------

class _AtlasSectionCard extends StatelessWidget {
  const _AtlasSectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Container(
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
              Expanded(
                child: Text(title, style: AppTheme.sectionLabel(atlas)),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? atlas.accentBlue.withValues(alpha: 0.16)
              : atlas.surfaceSubtle,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? atlas.accentBlue.withValues(alpha: 0.45)
                : atlas.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? atlas.accentBlue : atlas.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: atlas.textSecondary),
        ),
      ],
    );
  }
}
