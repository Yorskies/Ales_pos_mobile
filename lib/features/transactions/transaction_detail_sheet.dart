import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/network/api_exception.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/transactions/transaction_detail_models.dart';

final transactionDetailProvider = FutureProvider.autoDispose
    .family<TransactionDetail, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  final response = await client.getJson('/reports/transactions/$id');
  final data = response['data'];
  if (data is! Map) {
    throw const ApiException(message: 'Rincian transaksi tidak ditemukan.');
  }
  return TransactionDetail.fromJson(Map<String, dynamic>.from(data));
});

Future<void> showTransactionDetailSheet(
  BuildContext context, {
  required String transactionId,
}) {
  final atlas = AtlasColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: atlas.surface,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      side: BorderSide(color: atlas.border),
    ),
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) => _TransactionDetailContent(
        transactionId: transactionId,
        scrollController: scrollController,
      ),
    ),
  );
}

class _TransactionDetailContent extends ConsumerWidget {
  const _TransactionDetailContent({
    required this.transactionId,
    required this.scrollController,
  });

  final String transactionId;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(transactionDetailProvider(transactionId));
    final atlas = AtlasColors.of(context);

    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 38,
          height: 4,
          decoration: BoxDecoration(
            color: atlas.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: atlas.accentBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: atlas.accentBlue.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.receipt_long_outlined,
                  size: 18,
                  color: atlas.accentBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Transaksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    Text(
                      'Rincian faktur penjualan & margin item',
                      style: TextStyle(
                        fontSize: 12,
                        color: atlas.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: atlas.textSecondary, size: 20),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: atlas.borderSubtle),
        Expanded(
          child: detailAsync.when(
            loading: () => Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: atlas.accentBlue,
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyErrorView(
                title: 'Gagal Memuat Detail',
                message: err.toString(),
                isError: true,
                onRetry: () =>
                    ref.invalidate(transactionDetailProvider(transactionId)),
              ),
            ),
            data: (detail) {
              final h = detail.header;
              final profitColor = detail.totalProfit > 0
                  ? atlas.success
                  : (detail.totalProfit < 0
                      ? atlas.danger
                      : atlas.textSecondary);

              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  // Header Info Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: atlas.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NO. FAKTUR',
                                    style: AppTheme.sectionLabel(atlas),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    h.nomorFaktur,
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: atlas.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AtlasBadge(
                              label: h.isLunas
                                  ? '${h.tipeLabel.toUpperCase()} · LUNAS'
                                  : h.tipeLabel.toUpperCase(),
                              color: h.isCash ? atlas.success : atlas.warning,
                              mono: true,
                            ),
                          ],
                        ),
                        Divider(height: 20, color: atlas.borderSubtle),
                        _MetaGridRow(
                          leftLabel: 'WAKTU',
                          leftValue: formatDateTime(h.tanggal),
                          leftMono: true,
                          rightLabel: 'KASIR',
                          rightValue: '@${h.kasir}',
                          rightMono: true,
                        ),
                        const SizedBox(height: 10),
                        _MetaGridRow(
                          leftLabel: 'PELANGGAN',
                          leftValue: h.namaCustomer,
                          rightLabel: 'METODE BAYAR',
                          rightValue: h.noReferensi.isNotEmpty
                              ? '${h.metodeBayar} · ${h.noReferensi}'
                              : h.metodeBayar,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Text(
                        'ITEM PEMBELIAN (${detail.items.length})',
                        style: AppTheme.sectionLabel(atlas),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Container(
                    decoration: BoxDecoration(
                      color: atlas.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: detail.items.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Text(
                                'Tidak ada rincian item.',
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
                            itemCount: detail.items.length,
                            separatorBuilder: (_, _) =>
                                Divider(height: 1, color: atlas.borderSubtle),
                            itemBuilder: (context, index) {
                              final item = detail.items[index];
                              final itemColor = item.profit > 0
                                  ? atlas.success
                                  : (item.profit < 0
                                      ? atlas.danger
                                      : atlas.textSecondary);

                              return Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.namaItem,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: atlas.textPrimary,
                                                ),
                                              ),
                                              if (item.kodeItem.isNotEmpty)
                                                Text(
                                                  item.kodeItem,
                                                  style: AppTheme.monoStyle
                                                      .copyWith(
                                                    fontSize: 11,
                                                    color: atlas.textMuted,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          formatRupiah(item.subtotal),
                                          style: AppTheme.monoStyle.copyWith(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: atlas.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${formatQty(item.jumlah)} ${item.satuan} × ${formatRupiah(item.hargaJualSatuan)}',
                                            style: AppTheme.monoStyle.copyWith(
                                              fontSize: 11,
                                              color: atlas.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${item.profit > 0 ? '+' : ''}${formatRupiah(item.profit)} (${item.marginPct.toStringAsFixed(1)}%)',
                                          style: AppTheme.monoStyle.copyWith(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: itemColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (item.hargaBeliSatuan > 0) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Modal ${formatRupiah(item.hargaBeliSatuan)}/${item.satuan.isNotEmpty ? item.satuan : 'unit'}',
                                        style: AppTheme.monoStyle.copyWith(
                                          fontSize: 10,
                                          color: atlas.textMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 16),
                  // Ringkasan Total & Profit
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: atlas.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Total Tagihan',
                          value: formatRupiah(h.totalPenjualan),
                          bold: true,
                          valueSize: 16,
                        ),
                        const SizedBox(height: 6),
                        _SummaryRow(
                          label: 'Total Modal (HPP)',
                          value: formatRupiah(detail.totalCost),
                        ),
                        const SizedBox(height: 6),
                        _SummaryRow(
                          label: 'Estimasi Laba',
                          value:
                              '${detail.totalProfit > 0 ? '+' : ''}${formatRupiah(detail.totalProfit)} (${detail.totalMarginPct.toStringAsFixed(1)}%)',
                          valueColor: profitColor,
                          bold: true,
                        ),
                        if (!h.isCash || h.totalPiutang > 0) ...[
                          Divider(height: 18, color: atlas.borderSubtle),
                          _SummaryRow(
                            label: 'Dibayar',
                            value: formatRupiah(h.totalBayar),
                          ),
                          const SizedBox(height: 6),
                          _SummaryRow(
                            label: 'Sisa Piutang',
                            value: formatRupiah(h.totalPiutang),
                            valueColor: h.totalPiutang > 0
                                ? atlas.warning
                                : atlas.success,
                            bold: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MetaGridRow extends StatelessWidget {
  const _MetaGridRow({
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    this.leftMono = false,
    this.rightMono = false,
  });

  final String leftLabel;
  final String leftValue;
  final String rightLabel;
  final String rightValue;
  final bool leftMono;
  final bool rightMono;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(leftLabel, style: AppTheme.sectionLabel(atlas)),
              const SizedBox(height: 3),
              Text(
                leftValue,
                style: (leftMono ? AppTheme.monoStyle : const TextStyle())
                    .copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: atlas.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rightLabel, style: AppTheme.sectionLabel(atlas)),
              const SizedBox(height: 3),
              Text(
                rightValue,
                style: (rightMono ? AppTheme.monoStyle : const TextStyle())
                    .copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: atlas.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
    this.valueSize = 13,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: atlas.textSecondary),
          ),
        ),
        Text(
          value,
          style: AppTheme.monoStyle.copyWith(
            fontSize: valueSize,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: valueColor ?? atlas.textPrimary,
          ),
        ),
      ],
    );
  }
}
