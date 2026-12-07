import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/core/widgets/kpi_card.dart';
import 'package:mobile_pos/features/inventory_receivables/customer_debt_detail_sheet.dart';
import 'package:mobile_pos/features/inventory_receivables/item_detail_sheet.dart';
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
                'Stok & Piutang',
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
                      label: 'Stok & Peringatan',
                      active: _subTab == 0,
                      onTap: () => setState(() => _subTab = 0),
                    ),
                    _SegmentButton(
                      label: 'Piutang Pelanggan',
                      active: _subTab == 1,
                      onTap: () => setState(() => _subTab = 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _subTab == 0 ? const _StockSubTab() : const _ReceivablesSubTab(),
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
