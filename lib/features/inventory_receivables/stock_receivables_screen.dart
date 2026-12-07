import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/core/widgets/kpi_card.dart';
import 'package:mobile_pos/features/inventory_receivables/customer_debt_detail_sheet.dart';
import 'package:mobile_pos/features/inventory_receivables/item_detail_sheet.dart';
import 'package:mobile_pos/features/inventory_receivables/purchase_detail_sheet.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_provider.dart';
import 'package:mobile_pos/features/transactions/transactions_provider.dart';

class StockReceivablesScreen extends StatefulWidget {
  const StockReceivablesScreen({super.key});

  @override
  State<StockReceivablesScreen> createState() => _StockReceivablesScreenState();
}

class _StockReceivablesScreenState extends State<StockReceivablesScreen> {
  int _subTab = 0;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stok, Piutang & Beli',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: atlas.textPrimary,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: atlas.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: atlas.border),
                ),
                child: Row(
                  children: [
                    _SegmentButton(
                      label: 'Stok',
                      active: _subTab == 0,
                      onTap: () => setState(() => _subTab = 0),
                    ),
                    _SegmentButton(
                      label: 'Piutang',
                      active: _subTab == 1,
                      onTap: () => setState(() => _subTab = 1),
                    ),
                    _SegmentButton(
                      label: 'Pembelian',
                      active: _subTab == 2,
                      onTap: () => setState(() => _subTab = 2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch (_subTab) {
            0 => const _StockSubTab(),
            1 => const _ReceivablesSubTab(),
            _ => const _PurchasesSuppliersSubTab(),
          },
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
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
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? atlas.accentBlue.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            border: active
                ? Border.all(color: atlas.accentBlue.withValues(alpha: 0.4))
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? atlas.accentBlue : atlas.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchInput extends StatefulWidget {
  const _SearchInput({
    super.key,
    required this.hintText,
    required this.onChanged,
  });

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchInput> createState() => _SearchInputState();
}

class _SearchInputState extends State<_SearchInput> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return TextField(
      controller: _controller,
      onChanged: (v) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 400), () {
          widget.onChanged(v);
        });
        setState(() {});
      },
      style: TextStyle(fontSize: 13, color: atlas.textPrimary),
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: () {
                  _controller.clear();
                  _debounce?.cancel();
                  widget.onChanged('');
                  setState(() {});
                },
              ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final accent = activeColor ?? atlas.accentBlue;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : atlas.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? accent.withValues(alpha: 0.45) : atlas.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : atlas.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 1: STOK & PERINGATAN
// ---------------------------------------------------------------------------

class _StockSubTab extends ConsumerStatefulWidget {
  const _StockSubTab();

  @override
  ConsumerState<_StockSubTab> createState() => _StockSubTabState();
}

class _StockSubTabState extends ConsumerState<_StockSubTab> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      ref.read(stockListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockListProvider);
    final atlas = AtlasColors.of(context);

    final totalCount =
        state.isCatalogMode ? state.allItems.total : state.alerts.total;
    final isLoading =
        state.isCatalogMode ? state.allItems.isLoading : state.alerts.isLoading;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Column(
            children: [
              _SearchInput(
                hintText: state.isCatalogMode
                    ? 'Cari semua barang (nama / kode)...'
                    : 'Filter peringatan stok (nama / kode)...',
                onChanged: (q) =>
                    ref.read(stockListProvider.notifier).setQuery(q),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChipPill(
                      label: 'Semua Alert',
                      selected: state.mode == StockFilterMode.allAlerts,
                      onTap: () => ref
                          .read(stockListProvider.notifier)
                          .setMode(StockFilterMode.allAlerts),
                    ),
                    const SizedBox(width: 6),
                    _FilterChipPill(
                      label: 'Habis',
                      selected: state.mode == StockFilterMode.habis,
                      activeColor: atlas.danger,
                      onTap: () => ref
                          .read(stockListProvider.notifier)
                          .setMode(StockFilterMode.habis),
                    ),
                    const SizedBox(width: 6),
                    _FilterChipPill(
                      label: 'Menipis',
                      selected: state.mode == StockFilterMode.menipis,
                      activeColor: atlas.warning,
                      onTap: () => ref
                          .read(stockListProvider.notifier)
                          .setMode(StockFilterMode.menipis),
                    ),
                    const SizedBox(width: 6),
                    _FilterChipPill(
                      label: 'Cari Semua Barang',
                      selected: state.mode == StockFilterMode.allItems,
                      onTap: () => ref
                          .read(stockListProvider.notifier)
                          .setMode(StockFilterMode.allItems),
                    ),
                    if (!isLoading && totalCount > 0) ...[
                      const SizedBox(width: 10),
                      Center(
                        child: Text(
                          '${formatNumber(totalCount)} item',
                          style: AppTheme.monoStyle.copyWith(
                            fontSize: 11,
                            color: atlas.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: atlas.accentBlue,
            onRefresh: () => ref.read(stockListProvider.notifier).loadInitial(),
            child: state.isCatalogMode
                ? _buildCatalogBody(state, atlas)
                : _buildAlertsBody(state, atlas),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsBody(StockListState state, AtlasColors atlas) {
    final paged = state.alerts;
    if (paged.isLoading && paged.items.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: atlas.accentBlue,
        ),
      );
    }
    if (paged.error != null && paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyErrorView(
            title: 'Gagal Memuat Peringatan Stok',
            message: paged.error!,
            isError: true,
            onRetry: () => ref.read(stockListProvider.notifier).loadInitial(),
          ),
        ],
      );
    }
    if (paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          EmptyErrorView(
            message:
                'Stok aman — tidak ada barang laku yang habis atau menipis.',
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: paged.items.length + (paged.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index >= paged.items.length) {
          return _LoadMoreSpinner(color: atlas.accentBlue);
        }
        final item = paged.items[index];
        final tone = item.isHabis ? atlas.danger : atlas.warning;

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => showItemDetailSheet(context, itemId: item.idItem),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: atlas.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: item.isHabis
                    ? atlas.danger.withValues(alpha: 0.35)
                    : atlas.border,
              ),
            ),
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
                            item.namaItem,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: atlas.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.kodeItem} · ${item.kategori}',
                            style: AppTheme.monoStyle.copyWith(
                              fontSize: 11,
                              color: atlas.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AtlasBadge(
                      label: item.isHabis ? 'HABIS' : 'MENIPIS',
                      color: tone,
                      mono: true,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Sisa ${formatMultiUnitQty(item.sisaStok, item.units)}',
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tone,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Min ${formatMultiUnitQty(item.batasEfektif, item.units)} · Terjual ${formatMultiUnitQty(item.terjualDasar, item.units)}',
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 10,
                        color: atlas.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCatalogBody(StockListState state, AtlasColors atlas) {
    final paged = state.allItems;
    if (paged.isLoading && paged.items.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: atlas.accentBlue,
        ),
      );
    }
    if (paged.error != null && paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyErrorView(
            title: 'Gagal Memuat Daftar Barang',
            message: paged.error!,
            isError: true,
            onRetry: () => ref.read(stockListProvider.notifier).loadInitial(),
          ),
        ],
      );
    }
    if (paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          EmptyErrorView(
            message: 'Barang tidak ditemukan untuk kata kunci ini.',
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: paged.items.length + (paged.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index >= paged.items.length) {
          return _LoadMoreSpinner(color: atlas.accentBlue);
        }
        final item = paged.items[index];
        final stokColor = item.sisaStok <= 0 ? atlas.danger : atlas.success;
        final displayPrice = item.itemDetails.isNotEmpty
            ? item.itemDetails.first.hargaJual1
            : item.hargaJual;

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => showItemDetailSheet(context, itemId: item.idItem),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: atlas.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: atlas.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.namaItem,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: atlas.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.kodeItem} · ${item.kategori}',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 11,
                          color: atlas.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Stok ${formatMultiUnitQty(item.sisaStok, item.units)}',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: stokColor,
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
                      formatRupiah(displayPrice),
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap detail ›',
                      style: TextStyle(
                        fontSize: 10,
                        color: atlas.accentBlue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 2: PIUTANG PELANGGAN & RIWAYAT CICILAN
// ---------------------------------------------------------------------------

class _ReceivablesSubTab extends ConsumerStatefulWidget {
  const _ReceivablesSubTab();

  @override
  ConsumerState<_ReceivablesSubTab> createState() => _ReceivablesSubTabState();
}

class _ReceivablesSubTabState extends ConsumerState<_ReceivablesSubTab> {
  bool _showHistory = false;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      if (_showHistory) {
        ref.read(repaymentsListProvider.notifier).loadMore();
      } else {
        ref.read(debtorsListProvider.notifier).loadMore();
      }
    }
  }

  Future<void> _refreshAll() async {
    ref.invalidate(receivablesSummaryProvider);
    if (_showHistory) {
      await ref.read(repaymentsListProvider.notifier).loadInitial();
    } else {
      await ref.read(debtorsListProvider.notifier).loadInitial();
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(receivablesSummaryProvider);
    final debtorsState = ref.watch(debtorsListProvider);
    final repaymentsState = ref.watch(repaymentsListProvider);
    final atlas = AtlasColors.of(context);

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: _refreshAll,
      child: ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
        children: [
          summaryAsync.when(
            loading: () => const SizedBox(
              height: 92,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (_, _) => const SizedBox.shrink(),
            data: (summary) => Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        title: 'Total Piutang',
                        value: formatRupiah(summary.totalPiutang),
                        valueColor: summary.totalPiutang > 0
                            ? atlas.warning
                            : atlas.success,
                        subtitle: 'Rata-rata ${formatRupiah(summary.avgPiutang)}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: KpiCard(
                        title: 'Debitur Aktif',
                        value: formatNumber(summary.totalPelanggan),
                        subtitle: summary.topDebtor != null
                            ? 'Terbesar: ${summary.topDebtor!.nama}'
                            : 'Tidak ada debitur',
                        onTap: summary.topDebtor == null
                            ? null
                            : () => showCustomerDebtDetailSheet(
                                  context,
                                  customer: summary.topDebtor!,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

          if (!_showHistory && debtorsState.agingSummary != null) ...[
            _AgingBucketsRow(
              summary: debtorsState.agingSummary!,
              selectedUmur: debtorsState.umur,
              onSelect: (bucket) => ref
                  .read(debtorsListProvider.notifier)
                  .setUmur(debtorsState.umur == bucket ? null : bucket),
            ),
            const SizedBox(height: 12),
          ],

          Row(
            children: [
              _FilterChipPill(
                label: 'Daftar Debitur',
                selected: !_showHistory,
                onTap: () => setState(() => _showHistory = false),
              ),
              const SizedBox(width: 6),
              _FilterChipPill(
                label: 'Riwayat Cicilan',
                selected: _showHistory,
                onTap: () => setState(() => _showHistory = true),
              ),
              const Spacer(),
              Text(
                _showHistory
                    ? '${formatNumber(repaymentsState.paged.total)} bayar'
                    : '${formatNumber(debtorsState.paged.total)} orang',
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 11,
                  color: atlas.textMuted,
                ),
              ),
            ],
          ),
          if (!_showHistory) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 30,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChipPill(
                    label: 'Terbesar',
                    selected: debtorsState.sortBy == 'SisaPiutang',
                    onTap: () => ref
                        .read(debtorsListProvider.notifier)
                        .setSortBy('SisaPiutang'),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipPill(
                    label: 'Terlama',
                    selected: debtorsState.sortBy == 'umur',
                    onTap: () => ref
                        .read(debtorsListProvider.notifier)
                        .setSortBy('umur'),
                  ),
                  if (debtorsState.umur != null) ...[
                    const SizedBox(width: 6),
                    _FilterChipPill(
                      label: 'Reset Umur (${debtorsState.umur} hr)',
                      selected: true,
                      onTap: () =>
                          ref.read(debtorsListProvider.notifier).setUmur(null),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          _SearchInput(
            key: ValueKey(_showHistory),
            hintText: _showHistory
                ? 'Cari nama pelanggan atau keterangan cicilan...'
                : 'Cari nama, alamat, atau telepon debitur...',
            onChanged: (q) {
              if (_showHistory) {
                ref.read(repaymentsListProvider.notifier).setQuery(q);
              } else {
                ref.read(debtorsListProvider.notifier).setQuery(q);
              }
            },
          ),
          const SizedBox(height: 12),

          if (_showHistory)
            ..._buildRepaymentsList(repaymentsState.paged, atlas)
          else
            ..._buildDebtorsList(debtorsState.paged, atlas),
        ],
      ),
    );
  }

  List<Widget> _buildDebtorsList(
    PagedState<DebtorCustomer> paged,
    AtlasColors atlas,
  ) {
    final items = paged.items;
    if (paged.isLoading && items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: atlas.accentBlue,
            ),
          ),
        ),
      ];
    }
    if (paged.error != null && items.isEmpty) {
      return [
        EmptyErrorView(
          title: 'Gagal Memuat Daftar Debitur',
          message: paged.error!,
          isError: true,
          onRetry: () => ref.read(debtorsListProvider.notifier).loadInitial(),
        ),
      ];
    }
    if (items.isEmpty) {
      return const [
        EmptyErrorView(message: 'Tidak ada pelanggan berhutang.'),
      ];
    }

    return [
      for (final c in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showCustomerDebtDetailSheet(context, customer: c),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: atlas.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: atlas.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.nama,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: atlas.textPrimary,
                          ),
                        ),
                        if (c.telepon.isNotEmpty || c.alamat.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (c.telepon.isNotEmpty) c.telepon,
                              if (c.alamat.isNotEmpty) c.alamat,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: atlas.textSecondary,
                            ),
                          ),
                        ],
                        if (c.umurHari != null || c.jumlahNota > 0) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (c.umurHari != null) ...[
                                AtlasBadge(
                                  label: '${c.umurHari} HARI',
                                  color: c.umurHari! > 60
                                      ? atlas.danger
                                      : (c.umurHari! > 30
                                          ? atlas.warning
                                          : atlas.success),
                                  mono: true,
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (c.jumlahNota > 0)
                                Text(
                                  '${c.jumlahNota} nota belum lunas',
                                  style: AppTheme.monoStyle.copyWith(
                                    fontSize: 10,
                                    color: atlas.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatRupiah(c.sisaPiutang),
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: atlas.warning,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rincian ›',
                        style: TextStyle(fontSize: 10, color: atlas.accentBlue),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      if (paged.hasMore) _LoadMoreSpinner(color: atlas.accentBlue),
    ];
  }

  List<Widget> _buildRepaymentsList(
    PagedState<DebtRepaymentEntry> paged,
    AtlasColors atlas,
  ) {
    final items = paged.items;
    if (paged.isLoading && items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: atlas.accentBlue,
            ),
          ),
        ),
      ];
    }
    if (paged.error != null && items.isEmpty) {
      return [
        EmptyErrorView(
          title: 'Gagal Memuat Riwayat Cicilan',
          message: paged.error!,
          isError: true,
          onRetry: () =>
              ref.read(repaymentsListProvider.notifier).loadInitial(),
        ),
      ];
    }
    if (items.isEmpty) {
      return const [
        EmptyErrorView(message: 'Belum ada riwayat pelunasan piutang.'),
      ];
    }

    return [
      for (final rep in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rep.customerName.isNotEmpty
                                ? rep.customerName
                                : rep.nomorBukti,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: atlas.textPrimary,
                            ),
                          ),
                          Text(
                            rep.nomorBukti,
                            style: AppTheme.monoStyle.copyWith(
                              fontSize: 11,
                              color: atlas.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${formatRupiah(rep.jumlahBayar)}',
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: atlas.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    AtlasBadge(
                      label: rep.metodeBayar.toUpperCase(),
                      color: atlas.accentBlue,
                      mono: true,
                    ),
                    if (rep.noReferensi.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Ref: ${rep.noReferensi}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle.copyWith(
                            fontSize: 10,
                            color: atlas.textMuted,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sisa ${formatRupiah(rep.sisaSekarang)}',
                        textAlign: TextAlign.right,
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 11,
                          color: atlas.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatDateTime(rep.createdAt)} · @${rep.kasir}${rep.keterangan.isNotEmpty ? ' · ${rep.keterangan}' : ''}',
                  style: TextStyle(fontSize: 11, color: atlas.textMuted),
                ),
              ],
            ),
          ),
        ),
      if (paged.hasMore) _LoadMoreSpinner(color: atlas.accentBlue),
    ];
  }
}

class _AgingBucketsRow extends StatelessWidget {
  const _AgingBucketsRow({
    required this.summary,
    required this.selectedUmur,
    required this.onSelect,
  });

  final ReceivablesAgingSummary summary;
  final String? selectedUmur;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final buckets = [
      ('0-30', '0–30 Hari', summary.u0_30, atlas.success),
      ('31-60', '31–60 Hari', summary.u31_60, atlas.warning),
      ('61+', '>60 Hari', summary.u61Plus, atlas.danger),
    ];

    return Row(
      children: [
        for (var i = 0; i < buckets.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelect(buckets[i].$1),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selectedUmur == buckets[i].$1
                      ? buckets[i].$4.withValues(alpha: 0.14)
                      : atlas.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selectedUmur == buckets[i].$1
                        ? buckets[i].$4.withValues(alpha: 0.6)
                        : atlas.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buckets[i].$2,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: buckets[i].$4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatRupiah(buckets[i].$3),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PurchasesSuppliersSubTab extends ConsumerStatefulWidget {
  const _PurchasesSuppliersSubTab();

  @override
  ConsumerState<_PurchasesSuppliersSubTab> createState() =>
      _PurchasesSuppliersSubTabState();
}

class _PurchasesSuppliersSubTabState
    extends ConsumerState<_PurchasesSuppliersSubTab> {
  static final _dateFmt = DateFormat('dd MMM', 'id_ID');
  bool _showSuppliers = false;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      if (_showSuppliers) {
        ref.read(suppliersListProvider.notifier).loadMore();
      } else {
        ref.read(purchasesListProvider.notifier).loadMore();
      }
    }
  }

  Future<void> _pickDateRange(PurchasesListState state) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: state.dateFrom != null && state.dateTo != null
          ? DateTimeRange(start: state.dateFrom!, end: state.dateTo!)
          : DateTimeRange(
              start: now.subtract(const Duration(days: 29)),
              end: now,
            ),
    );
    if (picked != null) {
      await ref
          .read(purchasesListProvider.notifier)
          .setDateRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchasesState = ref.watch(purchasesListProvider);
    final suppliersState = ref.watch(suppliersListProvider);
    final atlas = AtlasColors.of(context);
    final hasRange =
        purchasesState.dateFrom != null && purchasesState.dateTo != null;

    return RefreshIndicator(
      color: atlas.accentBlue,
      onRefresh: () => _showSuppliers
          ? ref.read(suppliersListProvider.notifier).loadInitial()
          : ref.read(purchasesListProvider.notifier).loadInitial(),
      child: ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
        children: [
          Row(
            children: [
              _FilterChipPill(
                label: 'Riwayat Beli',
                selected: !_showSuppliers,
                onTap: () => setState(() => _showSuppliers = false),
              ),
              const SizedBox(width: 6),
              _FilterChipPill(
                label: 'Supplier',
                selected: _showSuppliers,
                onTap: () => setState(() => _showSuppliers = true),
              ),
              const Spacer(),
              Text(
                _showSuppliers
                    ? '${formatNumber(suppliersState.paged.total)} supplier'
                    : '${formatNumber(purchasesState.paged.total)} faktur',
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 11,
                  color: atlas.textMuted,
                ),
              ),
            ],
          ),
          if (!_showSuppliers) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                _FilterChipPill(
                  label: hasRange
                      ? '${_dateFmt.format(purchasesState.dateFrom!)} – ${_dateFmt.format(purchasesState.dateTo!)}'
                      : 'Pilih Tanggal',
                  selected: hasRange,
                  onTap: () => _pickDateRange(purchasesState),
                ),
                if (hasRange) ...[
                  const SizedBox(width: 6),
                  _FilterChipPill(
                    label: 'Reset',
                    selected: false,
                    onTap: () => ref
                        .read(purchasesListProvider.notifier)
                        .setDateRange(null, null),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 10),
          _SearchInput(
            key: ValueKey('purch_$_showSuppliers'),
            hintText: _showSuppliers
                ? 'Cari nama supplier...'
                : 'Cari no. faktur, supplier, atau nama barang...',
            onChanged: (q) {
              if (_showSuppliers) {
                ref.read(suppliersListProvider.notifier).setQuery(q);
              } else {
                ref.read(purchasesListProvider.notifier).setQuery(q);
              }
            },
          ),
          const SizedBox(height: 12),
          if (_showSuppliers)
            ..._buildSuppliersList(suppliersState.paged, atlas)
          else
            ..._buildPurchasesList(purchasesState.paged, atlas),
        ],
      ),
    );
  }

  List<Widget> _buildPurchasesList(
    PagedState<PurchaseRecord> paged,
    AtlasColors atlas,
  ) {
    final items = paged.items;
    if (paged.isLoading && items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: atlas.accentBlue,
            ),
          ),
        ),
      ];
    }
    if (paged.error != null && items.isEmpty) {
      return [
        EmptyErrorView(
          title: 'Gagal Memuat Pembelian',
          message: paged.error!,
          isError: true,
          onRetry: () => ref.read(purchasesListProvider.notifier).loadInitial(),
        ),
      ];
    }
    if (items.isEmpty) {
      return const [
        EmptyErrorView(message: 'Belum ada riwayat pembelian yang sesuai.'),
      ];
    }

    return [
      for (final p in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showPurchaseDetailSheet(context, purchase: p),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.namaSupplier,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: atlas.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              p.invoiceAsli.isNotEmpty
                                  ? '${p.nomorFaktur} · ${p.invoiceAsli}'
                                  : p.nomorFaktur,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 11,
                                color: atlas.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatRupiah(p.totalPembelian),
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: atlas.accentBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      AtlasBadge(
                        label: '${p.items.length} ITEM',
                        color: atlas.success,
                        mono: true,
                      ),
                      const Spacer(),
                      Text(
                        '@${p.kasir} · ${formatDateTime(p.tanggal)}',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 10,
                          color: atlas.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      if (paged.hasMore) _LoadMoreSpinner(color: atlas.accentBlue),
    ];
  }

  List<Widget> _buildSuppliersList(
    PagedState<SupplierItem> paged,
    AtlasColors atlas,
  ) {
    final items = paged.items;
    if (paged.isLoading && items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: atlas.accentBlue,
            ),
          ),
        ),
      ];
    }
    if (paged.error != null && items.isEmpty) {
      return [
        EmptyErrorView(
          title: 'Gagal Memuat Supplier',
          message: paged.error!,
          isError: true,
          onRetry: () => ref.read(suppliersListProvider.notifier).loadInitial(),
        ),
      ];
    }
    if (items.isEmpty) {
      return const [
        EmptyErrorView(message: 'Tidak ada data supplier.'),
      ];
    }

    return [
      for (final s in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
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
                    Expanded(
                      child: Text(
                        s.nama,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: atlas.textPrimary,
                        ),
                      ),
                    ),
                    if (s.kota.isNotEmpty)
                      AtlasBadge(
                        label: s.kota.toUpperCase(),
                        color: atlas.accentBlue,
                        mono: true,
                      ),
                  ],
                ),
                if (s.telepon.isNotEmpty || s.alamat.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (s.telepon.isNotEmpty) s.telepon,
                      if (s.alamat.isNotEmpty) s.alamat,
                    ].join(' · '),
                    style: TextStyle(fontSize: 11, color: atlas.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ),
      if (paged.hasMore) _LoadMoreSpinner(color: atlas.accentBlue),
    ];
  }
}

class _LoadMoreSpinner extends StatelessWidget {
  const _LoadMoreSpinner({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
      ),
    );
  }
}
