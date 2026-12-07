import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/core/widgets/kpi_card.dart';
import 'package:mobile_pos/features/daily_recap/daily_recap_models.dart';
import 'package:mobile_pos/features/daily_recap/daily_recap_provider.dart';
import 'package:mobile_pos/features/transactions/transaction_detail_sheet.dart';

class DailyRecapScreen extends ConsumerStatefulWidget {
  const DailyRecapScreen({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  ConsumerState<DailyRecapScreen> createState() => _DailyRecapScreenState();
}

class _DailyRecapScreenState extends ConsumerState<DailyRecapScreen> {
  static final _isoFmt = DateFormat('yyyy-MM-dd');
  static final _displayFmt = DateFormat('EEE, dd MMM yyyy', 'id_ID');

  late DateTime _selectedDate;
  String _nonCashFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final init = widget.initialDate ?? now;
    _selectedDate = DateTime(init.year, init.month, init.day);
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _canGoNext => _selectedDate.isBefore(_today);

  void _stepDate(int days) {
    final next = _selectedDate.add(Duration(days: days));
    if (next.isAfter(_today)) return;
    setState(() => _selectedDate = next);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: _today,
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final iso = _isoFmt.format(_selectedDate);
    final asyncRecap = ref.watch(dailyRecapProvider(iso));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap Harian'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(dailyRecapProvider(iso)),
            icon: Icon(Icons.refresh_rounded, size: 20, color: atlas.accentBlue),
          ),
        ],
      ),
      body: Column(
        children: [
          // Pemilih tanggal tunggal
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: atlas.surface,
              border: Border(bottom: BorderSide(color: atlas.borderSubtle)),
            ),
            child: Row(
              children: [
                _DateNavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => _stepDate(-1),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: atlas.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: atlas.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: atlas.accentBlue,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _displayFmt.format(_selectedDate),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: atlas.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _DateNavButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: _canGoNext ? () => _stepDate(1) : null,
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: atlas.accentBlue,
              onRefresh: () async {
                ref.invalidate(dailyRecapProvider(iso));
                await ref.read(dailyRecapProvider(iso).future);
              },
              child: asyncRecap.when(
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
                      title: 'Gagal Memuat Rekap Harian',
                      message: err.toString(),
                      isError: true,
                      onRetry: () => ref.invalidate(dailyRecapProvider(iso)),
                    ),
                  ],
                ),
                data: (recap) => _buildContent(context, recap, atlas),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    DailyRecapData recap,
    AtlasColors atlas,
  ) {
    final filteredNonCash = _nonCashFilter == 'Semua'
        ? recap.rincianNonTunai
        : recap.rincianNonTunai
            .where((item) => item.metode == _nonCashFilter)
            .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // 1. Status Tutup Kasir
        _ClosingStatusCard(closing: recap.penutupan),
        const SizedBox(height: 14),

        // 2. Ringkasan 2x2 KPI
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Uang Masuk Bersih',
                value: formatRupiah(recap.total.bersih),
                valueColor: atlas.success,
                subtitle: 'Semua metode bayar',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                title: 'Omzet Nota',
                value: formatRupiah(recap.ringkasan.omzetNota),
                subtitle: '${formatNumber(recap.ringkasan.transaksi)} nota',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Piutang Baru',
                value: formatRupiah(recap.ringkasan.piutangBaru),
                valueColor: recap.ringkasan.piutangBaru > 0
                    ? atlas.warning
                    : atlas.textPrimary,
                subtitle: 'Pelunasan ${formatRupiah(recap.total.pelunasan)}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                title: 'Nota Diubah/Hapus',
                value: formatNumber(recap.ringkasan.notaDiubah),
                valueColor: recap.ringkasan.notaDiubah > 0
                    ? atlas.warning
                    : atlas.textPrimary,
                subtitle: recap.ringkasan.notaDiubah > 0
                    ? 'Lihat rincian di bawah'
                    : 'Tidak ada perubahan',
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),
        // 3. Per Metode Pembayaran
        _RecapCard(
          title: 'KAS & MUTASI PER METODE',
          child: Column(
            children: [
              for (var i = 0; i < recap.perMetode.length; i++) ...[
                if (i > 0) Divider(height: 18, color: atlas.borderSubtle),
                _MethodBreakdownRow(row: recap.perMetode[i]),
              ],
              Divider(height: 20, color: atlas.border),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total Bersih',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    formatRupiah(recap.total.bersih),
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: atlas.success,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),
        // 4. Rincian Non-Tunai (Transfer & QRIS)
        _RecapCard(
          title: 'RINCIAN NON-TUNAI (${recap.rincianNonTunai.length})',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in const ['Semua', 'Transfer', 'QRIS']) ...[
                if (f != 'Semua') const SizedBox(width: 4),
                _MiniChip(
                  label: f,
                  selected: _nonCashFilter == f,
                  onTap: () => setState(() => _nonCashFilter = f),
                ),
              ],
            ],
          ),
          child: filteredNonCash.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Tidak ada transaksi non-tunai pada tanggal ini.',
                    style: TextStyle(fontSize: 12, color: atlas.textSecondary),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < filteredNonCash.length; i++) ...[
                      if (i > 0) Divider(height: 16, color: atlas.borderSubtle),
                      _NonCashRow(
                        item: filteredNonCash[i],
                        onTap: filteredNonCash[i].isPenjualan &&
                                filteredNonCash[i].id.isNotEmpty
                            ? () => showTransactionDetailSheet(
                                  context,
                                  transactionId: filteredNonCash[i].id,
                                )
                            : null,
                      ),
                    ],
                  ],
                ),
        ),

        const SizedBox(height: 14),
        // 5. Per Kasir
        _RecapCard(
          title: 'REKAP PER KASIR (${recap.perKasir.length})',
          child: recap.perKasir.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Belum ada penerimaan kasir pada tanggal ini.',
                    style: TextStyle(fontSize: 12, color: atlas.textSecondary),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < recap.perKasir.length; i++) ...[
                      if (i > 0) Divider(height: 18, color: atlas.borderSubtle),
                      _CashierRecapRow(row: recap.perKasir[i]),
                    ],
                  ],
                ),
        ),

        // 6. Perubahan Nota Hari Ini
        if (recap.perubahan.isNotEmpty) ...[
          const SizedBox(height: 14),
          _RecapCard(
            title: 'NOTA DIEDIT / DIHAPUS HARI INI (${recap.perubahan.length})',
            child: Column(
              children: [
                for (var i = 0; i < recap.perubahan.length; i++) ...[
                  if (i > 0) Divider(height: 14, color: atlas.borderSubtle),
                  _ChangeRow(item: recap.perubahan[i]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DateNavButton extends StatelessWidget {
  const _DateNavButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final enabled = onTap != null;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: atlas.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: atlas.border),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? atlas.textPrimary : atlas.textMuted.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _ClosingStatusCard extends StatelessWidget {
  const _ClosingStatusCard({required this.closing});

  final DailyRecapClosing? closing;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final c = closing;

    if (c == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: atlas.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: atlas.border),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_open_outlined, size: 18, color: atlas.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Belum Tutup Kasir',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: atlas.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pencatatan tutup kasir dilakukan di komputer kasir toko.',
                    style: TextStyle(fontSize: 11, color: atlas.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final isExact = c.selisih.abs() < 0.01;
    final isOver = c.selisih > 0;
    final statusColor =
        isExact ? atlas.success : (isOver ? atlas.accentBlue : atlas.danger);
    final statusLabel = isExact
        ? 'PAS'
        : (isOver
            ? 'LEBIH +${formatRupiah(c.selisih)}'
            : 'KURANG ${formatRupiah(c.selisih)}');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: atlas.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: c.berubahSejakTutup
              ? atlas.warning.withValues(alpha: 0.6)
              : statusColor.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined, size: 17, color: statusColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tutup Kasir Tersimpan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: atlas.textPrimary,
                  ),
                ),
              ),
              AtlasBadge(label: statusLabel, color: statusColor, mono: true),
            ],
          ),
          if (c.berubahSejakTutup) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: atlas.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: atlas.warning.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: atlas.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Kas tunai sistem berubah sejak catatan tutup kasir disimpan. Perlu pengecekan ulang di toko.',
                      style: TextStyle(fontSize: 11, color: atlas.warning),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          _ClosingMetricRow(label: 'Modal Awal', value: formatRupiah(c.modalAwal)),
          _ClosingMetricRow(
            label: 'Tunai Sistem Saat Tutup',
            value: formatRupiah(c.tunaiSistem),
          ),
          _ClosingMetricRow(
            label: 'Seharusnya di Laci',
            value: formatRupiah(c.kasSeharusnya),
          ),
          _ClosingMetricRow(
            label: 'Tunai Dihitung Fisik',
            value: formatRupiah(c.tunaiDihitung),
            bold: true,
          ),
          if (c.catatan.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan: ${c.catatan}',
              style: TextStyle(fontSize: 11, color: atlas.textSecondary),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Oleh @${c.closedBy.isNotEmpty ? c.closedBy : '-'} · ${formatDateTime(c.updatedAt)}',
            style: AppTheme.monoStyle.copyWith(
              fontSize: 10,
              color: atlas.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosingMetricRow extends StatelessWidget {
  const _ClosingMetricRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: bold ? atlas.textPrimary : atlas.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTheme.monoStyle.copyWith(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: atlas.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecapCard extends StatelessWidget {
  const _RecapCard({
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

class _MethodBreakdownRow extends StatelessWidget {
  const _MethodBreakdownRow({required this.row});

  final DailyRecapMethodRow row;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final isTunai = row.metode.toLowerCase() == 'tunai';
    final parts = <String>[
      'Jual ${formatRupiah(row.penjualan)}',
      if (row.pelunasan > 0) 'Lunas ${formatRupiah(row.pelunasan)}',
      if (row.tukarTambah > 0) 'Tukar +${formatRupiah(row.tukarTambah)}',
      if (row.returKeluar > 0) 'Retur -${formatRupiah(row.returKeluar)}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AtlasBadge(
              label: row.metode.toUpperCase(),
              color: isTunai ? atlas.success : atlas.accentBlue,
              mono: true,
            ),
            const Spacer(),
            Text(
              formatRupiah(row.bersih),
              style: AppTheme.monoStyle.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: atlas.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          parts.join(' · '),
          style: AppTheme.monoStyle.copyWith(
            fontSize: 10,
            color: atlas.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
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
          color: selected
              ? atlas.accentBlue.withValues(alpha: 0.16)
              : atlas.surfaceSubtle,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? atlas.accentBlue.withValues(alpha: 0.45)
                : atlas.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? atlas.accentBlue : atlas.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _NonCashRow extends StatelessWidget {
  const _NonCashRow({required this.item, this.onTap});

  final DailyRecapNonCashItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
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
                      item.nomor,
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    Text(
                      item.pelanggan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: atlas.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(item.jumlah),
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: atlas.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              AtlasBadge(
                label: item.metode.toUpperCase(),
                color: atlas.accentBlue,
                mono: true,
              ),
              const SizedBox(width: 6),
              AtlasBadge(
                label: item.isPenjualan ? 'PENJUALAN' : 'PELUNASAN',
                color: item.isPenjualan ? atlas.success : atlas.warning,
                mono: true,
              ),
              const Spacer(),
              Text(
                '@${item.kasir} · ${formatTimeShort(item.waktu)}',
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 10,
                  color: atlas.textMuted,
                ),
              ),
            ],
          ),
          if (item.noReferensi.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Ref: ${item.noReferensi}',
              style: AppTheme.monoStyle.copyWith(
                fontSize: 10,
                color: atlas.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CashierRecapRow extends StatelessWidget {
  const _CashierRecapRow({required this.row});

  final DailyRecapCashierRow row;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '@${row.kasir} (${row.transaksi} nota)',
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: atlas.textPrimary,
                ),
              ),
            ),
            Text(
              formatRupiah(row.bersih),
              style: AppTheme.monoStyle.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: atlas.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Tunai ${formatRupiah(row.tunai)} · Transfer ${formatRupiah(row.transfer)} · QRIS ${formatRupiah(row.qris)}',
          style: AppTheme.monoStyle.copyWith(
            fontSize: 10,
            color: atlas.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.item});

  final DailyRecapChangeItem item;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Row(
      children: [
        AtlasBadge(
          label: item.isDelete ? 'HAPUS' : 'EDIT',
          color: item.isDelete ? atlas.danger : atlas.warning,
          mono: true,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            item.nomor,
            style: AppTheme.monoStyle.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: atlas.textPrimary,
            ),
          ),
        ),
        Text(
          '@${item.oleh} · ${formatTimeShort(item.waktu)}',
          style: AppTheme.monoStyle.copyWith(
            fontSize: 10,
            color: atlas.textMuted,
          ),
        ),
      ],
    );
  }
}
