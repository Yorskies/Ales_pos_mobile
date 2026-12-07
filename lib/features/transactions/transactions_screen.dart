import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/features/transactions/return_detail_sheet.dart';
import 'package:mobile_pos/features/transactions/transaction_detail_sheet.dart';
import 'package:mobile_pos/features/transactions/transactions_models.dart';
import 'package:mobile_pos/features/transactions/transactions_provider.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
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
                'Transaksi & Audit',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: atlas.textPrimary,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 12),
              _AtlasSubTabBar(
                selectedIndex: _subTab,
                labels: const ['Penjualan', 'Retur', 'Audit Log'],
                onSelected: (index) => setState(() => _subTab = index),
              ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _subTab,
            children: const [
              _SalesSubTab(),
              _ReturnsSubTab(),
              _AuditLogSubTab(),
            ],
          ),
        ),
      ],
    );
  }
}

class _AtlasSubTabBar extends StatelessWidget {
  const _AtlasSubTabBar({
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
        children: List.generate(labels.length, (index) {
          final active = index == selectedIndex;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(7),
              onTap: () => onSelected(index),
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
                  labels[index],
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
        }),
      ),
    );
  }
}

class _DebouncedSearchField extends StatefulWidget {
  const _DebouncedSearchField({
    required this.hintText,
    required this.onChanged,
  });

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  State<_DebouncedSearchField> createState() => _DebouncedSearchFieldState();
}

class _DebouncedSearchFieldState extends State<_DebouncedSearchField> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _handleText(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      widget.onChanged(value);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return TextField(
      controller: _controller,
      onChanged: _handleText,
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.onClear,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final VoidCallback? onClear;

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
            if (onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close, size: 13, color: fg),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 1: PENJUALAN
// ---------------------------------------------------------------------------

class _SalesSubTab extends ConsumerStatefulWidget {
  const _SalesSubTab();

  @override
  ConsumerState<_SalesSubTab> createState() => _SalesSubTabState();
}

class _SalesSubTabState extends ConsumerState<_SalesSubTab> {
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
      ref.read(salesListProvider.notifier).loadMore();
    }
  }

  Future<void> _pickDate(DateTime? current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      ref.read(salesListProvider.notifier).setDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(salesListProvider);
    final paged = state.paged;
    final atlas = AtlasColors.of(context);
    final dateFmt = DateFormat('dd MMM yyyy', 'id_ID');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Column(
            children: [
              _DebouncedSearchField(
                hintText: 'Cari no. faktur, pelanggan, kasir, atau barang...',
                onChanged: (q) =>
                    ref.read(salesListProvider.notifier).setSearch(q),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterPill(
                      label: 'Semua',
                      selected: !state.hasDebtOnly && state.metode == null,
                      onTap: () {
                        final notifier = ref.read(salesListProvider.notifier);
                        if (state.hasDebtOnly) notifier.setHasDebtOnly(false);
                        if (state.metode != null) notifier.setMetode(null);
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Berhutang',
                      selected: state.hasDebtOnly,
                      onTap: () => ref
                          .read(salesListProvider.notifier)
                          .setHasDebtOnly(!state.hasDebtOnly),
                    ),
                    for (final m in const ['Tunai', 'Transfer', 'QRIS']) ...[
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: m,
                        selected: state.metode == m,
                        onTap: () => ref
                            .read(salesListProvider.notifier)
                            .setMetode(state.metode == m ? null : m),
                      ),
                    ],
                    const SizedBox(width: 8),
                    _FilterPill(
                      icon: Icons.calendar_today_outlined,
                      label: state.date != null
                          ? dateFmt.format(state.date!)
                          : 'Tanggal',
                      selected: state.date != null,
                      onTap: () => _pickDate(state.date),
                      onClear: state.date != null
                          ? () =>
                              ref.read(salesListProvider.notifier).setDate(null)
                          : null,
                    ),
                    if (!paged.isLoading && paged.total > 0) ...[
                      const SizedBox(width: 10),
                      Center(
                        child: Text(
                          '${formatNumber(paged.total)} nota',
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
            onRefresh: () => ref.read(salesListProvider.notifier).loadInitial(),
            child: _buildBody(paged, atlas),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(PagedState<TransactionRow> paged, AtlasColors atlas) {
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
            title: 'Gagal Memuat Penjualan',
            message: paged.error!,
            isError: true,
            onRetry: () => ref.read(salesListProvider.notifier).loadInitial(),
          ),
        ],
      );
    }
    if (paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          EmptyErrorView(
            message: 'Tidak ada transaksi penjualan yang sesuai filter.',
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
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: atlas.accentBlue,
                ),
              ),
            ),
          );
        }
        final tx = paged.items[index];
        return _SalesCard(
          tx: tx,
          onTap: () => showTransactionDetailSheet(
            context,
            transactionId: tx.id,
          ),
        );
      },
    );
  }
}

class _SalesCard extends StatelessWidget {
  const _SalesCard({required this.tx, required this.onTap});

  final TransactionRow tx;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final profitColor = tx.profit > 0
        ? atlas.success
        : (tx.profit < 0 ? atlas.danger : atlas.textSecondary);
    final badgeColor = tx.isCash ? atlas.success : atlas.warning;
    final badgeLabel = tx.isLunas
        ? '${tx.tipeLabel.toUpperCase()} · LUNAS'
        : tx.tipeLabel.toUpperCase();

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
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
                        tx.nomorFaktur,
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: atlas.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tx.namaCustomer,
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
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatRupiah(tx.totalPenjualan),
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${tx.profit > 0 ? '+' : ''}${formatRupiah(tx.profit)} (${tx.marginPct.toStringAsFixed(1)}%)',
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: profitColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (tx.itemPreview != null && tx.itemPreview!.lines.isNotEmpty) ...[
              const SizedBox(height: 8),
              _ItemPreviewBox(preview: tx.itemPreview!),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                AtlasBadge(label: badgeLabel, color: badgeColor, mono: true),
                if (tx.metodeBayar.toLowerCase() != 'tunai') ...[
                  const SizedBox(width: 6),
                  AtlasBadge(
                    label: tx.metodeBayar.toUpperCase(),
                    color: atlas.accentBlue,
                    mono: true,
                  ),
                ],
                if (tx.totalPiutang > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    'Sisa ${formatRupiah(tx.totalPiutang)}',
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: atlas.warning,
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  '@${tx.kasir} · ${formatTimeShort(tx.tanggal)}',
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 10,
                    color: atlas.textMuted,
                  ),
                ),
              ],
            ),
            if (tx.noReferensi.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                'Ref: ${tx.noReferensi}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 10,
                  color: atlas.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ItemPreviewBox extends StatelessWidget {
  const _ItemPreviewBox({required this.preview});

  final ItemPreview preview;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: atlas.surfaceSubtle,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: atlas.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in preview.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Row(
                children: [
                  if (line.tipe != null) ...[
                    Text(
                      line.tipe == 'Returned' ? '− ' : '+ ',
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: line.tipe == 'Returned'
                            ? atlas.danger
                            : atlas.accentBlue,
                      ),
                    ),
                  ],
                  Expanded(
                    child: Text(
                      line.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            line.cocok ? FontWeight.w700 : FontWeight.w400,
                        color: line.cocok
                            ? atlas.accentBlue
                            : atlas.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${formatQty(line.jumlah)} ${line.satuan}',
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 10,
                      color: atlas.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          if (preview.hiddenCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '+${preview.hiddenCount} barang lainnya',
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 10,
                  color: atlas.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 2: RETUR
// ---------------------------------------------------------------------------

class _ReturnsSubTab extends ConsumerStatefulWidget {
  const _ReturnsSubTab();

  @override
  ConsumerState<_ReturnsSubTab> createState() => _ReturnsSubTabState();
}

class _ReturnsSubTabState extends ConsumerState<_ReturnsSubTab> {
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
      ref.read(returnsListProvider.notifier).loadMore();
    }
  }

  Future<void> _pickDate(DateTime? current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      ref.read(returnsListProvider.notifier).setDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(returnsListProvider);
    final paged = state.paged;
    final atlas = AtlasColors.of(context);
    final dateFmt = DateFormat('dd MMM yyyy', 'id_ID');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Column(
            children: [
              _DebouncedSearchField(
                hintText: 'Cari no. retur, pelanggan, kasir, atau barang...',
                onChanged: (q) =>
                    ref.read(returnsListProvider.notifier).setSearch(q),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _FilterPill(
                    icon: Icons.calendar_today_outlined,
                    label: state.date != null
                        ? dateFmt.format(state.date!)
                        : 'Semua Tanggal',
                    selected: state.date != null,
                    onTap: () => _pickDate(state.date),
                    onClear: state.date != null
                        ? () =>
                            ref.read(returnsListProvider.notifier).setDate(null)
                        : null,
                  ),
                  const Spacer(),
                  if (!paged.isLoading && paged.total > 0)
                    Text(
                      '${formatNumber(paged.total)} retur',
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
        Expanded(
          child: RefreshIndicator(
            color: atlas.accentBlue,
            onRefresh: () =>
                ref.read(returnsListProvider.notifier).loadInitial(),
            child: _buildBody(paged, atlas),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(PagedState<ReturnRow> paged, AtlasColors atlas) {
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
            title: 'Gagal Memuat Retur',
            message: paged.error!,
            isError: true,
            onRetry: () => ref.read(returnsListProvider.notifier).loadInitial(),
          ),
        ],
      );
    }
    if (paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          EmptyErrorView(
            message: 'Tidak ada data retur yang sesuai filter.',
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
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: atlas.accentBlue,
                ),
              ),
            ),
          );
        }
        final ret = paged.items[index];
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => showReturnDetailSheet(context, returnId: ret.id),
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
                            ret.nomorRetur,
                            style: AppTheme.monoStyle.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: atlas.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ret.namaCustomer,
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
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Retur ${formatRupiah(ret.totalNilaiRetur)}',
                          style: AppTheme.monoStyle.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: atlas.danger,
                          ),
                        ),
                        if (ret.totalNilaiPengganti > 0)
                          Text(
                            'Tukar ${formatRupiah(ret.totalNilaiPengganti)}',
                            style: AppTheme.monoStyle.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: atlas.accentBlue,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (ret.itemPreview != null &&
                    ret.itemPreview!.lines.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _ItemPreviewBox(preview: ret.itemPreview!),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    AtlasBadge(
                      label: ret.metodePenyelesaian.toUpperCase(),
                      color: atlas.warning,
                      mono: true,
                    ),
                    const Spacer(),
                    Text(
                      '@${ret.kasir} · ${formatTimeShort(ret.tanggal)}',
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
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-TAB 3: AUDIT LOG
// ---------------------------------------------------------------------------

class _AuditLogSubTab extends ConsumerStatefulWidget {
  const _AuditLogSubTab();

  @override
  ConsumerState<_AuditLogSubTab> createState() => _AuditLogSubTabState();
}

class _AuditLogSubTabState extends ConsumerState<_AuditLogSubTab> {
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
      ref.read(auditLogListProvider.notifier).loadMore();
    }
  }

  Future<void> _pickDate(DateTime? current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      ref.read(auditLogListProvider.notifier).setDate(picked);
    }
  }

  Future<void> _pickEntityType(String? current) async {
    final atlas = AtlasColors.of(context);
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: atlas.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: atlas.border),
      ),
      builder: (sheetCtx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text('FILTER ENTITAS', style: AppTheme.sectionLabel(atlas)),
            ),
            ListTile(
              title: const Text('Semua Entitas'),
              trailing: current == null
                  ? Icon(Icons.check, color: atlas.accentBlue, size: 18)
                  : null,
              onTap: () => Navigator.of(sheetCtx).pop(''),
            ),
            for (final entry in auditEntityLabels.entries)
              ListTile(
                title: Text(entry.value),
                trailing: current == entry.key
                    ? Icon(Icons.check, color: atlas.accentBlue, size: 18)
                    : null,
                onTap: () => Navigator.of(sheetCtx).pop(entry.key),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      ref
          .read(auditLogListProvider.notifier)
          .setEntityType(selected.isEmpty ? null : selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(auditLogListProvider);
    final paged = state.paged;
    final atlas = AtlasColors.of(context);
    final dateFmt = DateFormat('dd MMM yyyy', 'id_ID');

    const actionOptions = <(String?, String)>[
      (null, 'Semua'),
      ('update', 'Diubah'),
      ('delete', 'Dihapus'),
      ('create', 'Dibuat'),
      ('repay', 'Pelunasan'),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Column(
            children: [
              _DebouncedSearchField(
                hintText: 'Cari label, ID, atau username...',
                onChanged: (q) =>
                    ref.read(auditLogListProvider.notifier).setSearch(q),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final opt in actionOptions) ...[
                      _FilterPill(
                        label: opt.$2,
                        selected: state.action == opt.$1,
                        onTap: () => ref
                            .read(auditLogListProvider.notifier)
                            .setAction(opt.$1),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _FilterPill(
                      icon: Icons.layers_outlined,
                      label: state.entityType != null
                          ? (auditEntityLabels[state.entityType!] ??
                              state.entityType!)
                          : 'Entitas',
                      selected: state.entityType != null,
                      onTap: () => _pickEntityType(state.entityType),
                      onClear: state.entityType != null
                          ? () => ref
                              .read(auditLogListProvider.notifier)
                              .setEntityType(null)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    _FilterPill(
                      icon: Icons.calendar_today_outlined,
                      label: state.date != null
                          ? dateFmt.format(state.date!)
                          : 'Tanggal',
                      selected: state.date != null,
                      onTap: () => _pickDate(state.date),
                      onClear: state.date != null
                          ? () => ref
                              .read(auditLogListProvider.notifier)
                              .setDate(null)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: atlas.accentBlue,
            onRefresh: () =>
                ref.read(auditLogListProvider.notifier).loadInitial(),
            child: _buildBody(paged, atlas),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(PagedState<AuditLogEntry> paged, AtlasColors atlas) {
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
            title: 'Gagal Memuat Audit Log',
            message: paged.error!,
            isError: true,
            onRetry: () =>
                ref.read(auditLogListProvider.notifier).loadInitial(),
          ),
        ],
      );
    }
    if (paged.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          EmptyErrorView(
            message: 'Belum ada jejak audit untuk filter ini.',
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
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: atlas.accentBlue,
                ),
              ),
            ),
          );
        }
        return _AuditLogCard(entry: paged.items[index]);
      },
    );
  }
}

class _AuditLogCard extends StatefulWidget {
  const _AuditLogCard({required this.entry});

  final AuditLogEntry entry;

  @override
  State<_AuditLogCard> createState() => _AuditLogCardState();
}

class _AuditLogCardState extends State<_AuditLogCard> {
  bool _expanded = false;

  Color _actionColor(AtlasColors atlas, String action) => switch (action) {
        'create' => atlas.success,
        'update' => atlas.warning,
        'delete' => atlas.danger,
        'repay' => atlas.accentBlue,
        'reset_password' => const Color(0xFFA78BFA),
        _ => atlas.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final e = widget.entry;
    final diffRows = _expanded ? e.computeDiff() : const <AuditDiffRow>[];
    final hasPayload = e.before != null || e.after != null;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: hasPayload ? () => setState(() => _expanded = !_expanded) : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: atlas.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: e.action == 'delete'
                ? atlas.danger.withValues(alpha: 0.35)
                : atlas.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AtlasBadge(
                  label: e.actionLabel.toUpperCase(),
                  color: _actionColor(atlas, e.action),
                  mono: true,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.entityTypeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: atlas.textSecondary,
                    ),
                  ),
                ),
                if (hasPayload)
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: atlas.textMuted,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              e.entityLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: atlas.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '@${e.username}',
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: atlas.accentBlue,
                  ),
                ),
                const Spacer(),
                Text(
                  formatDateTime(e.createdAt),
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 10,
                    color: atlas.textMuted,
                  ),
                ),
              ],
            ),
            if (_expanded) ...[
              Divider(height: 20, color: atlas.borderSubtle),
              if (diffRows.isEmpty)
                Text(
                  'Tidak ada rincian perubahan tercatat.',
                  style: TextStyle(fontSize: 11, color: atlas.textMuted),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.action == 'update'
                          ? 'PERUBAHAN (${diffRows.length} FIELD)'
                          : 'DATA TERCATAT (${diffRows.length} FIELD)',
                      style: AppTheme.sectionLabel(atlas),
                    ),
                    const SizedBox(height: 8),
                    for (final row in diffRows.take(25))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: atlas.surfaceSubtle,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: atlas.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.path,
                                style: AppTheme.monoStyle.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: atlas.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              if (row.before != null)
                                Text(
                                  '− ${row.before}',
                                  style: AppTheme.monoStyle.copyWith(
                                    fontSize: 11,
                                    color: atlas.danger,
                                  ),
                                ),
                              if (row.after != null)
                                Text(
                                  '+ ${row.after}',
                                  style: AppTheme.monoStyle.copyWith(
                                    fontSize: 11,
                                    color: atlas.success,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (diffRows.length > 25)
                      Text(
                        '+${diffRows.length - 25} field lainnya',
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
    );
  }
}
