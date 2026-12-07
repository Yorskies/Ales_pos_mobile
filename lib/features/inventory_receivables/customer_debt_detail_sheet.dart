import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_provider.dart';
import 'package:mobile_pos/features/transactions/transaction_detail_sheet.dart';

final _customerDebtDetailProvider =
    FutureProvider.autoDispose.family<CustomerDebtDetail, String>((ref, id) {
  return ref
      .watch(stockReceivablesRepositoryProvider)
      .fetchCustomerDebtDetail(id);
});

Future<void> showCustomerDebtDetailSheet(
  BuildContext context, {
  required DebtorCustomer customer,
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
      initialChildSize: 0.8,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) => _CustomerDebtDetailContent(
        customer: customer,
        scrollController: scrollController,
      ),
    ),
  );
}

class _CustomerDebtDetailContent extends ConsumerWidget {
  const _CustomerDebtDetailContent({
    required this.customer,
    required this.scrollController,
  });

  final DebtorCustomer customer;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetail = ref.watch(_customerDebtDetailProvider(customer.id));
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
                  color: atlas.warning.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: atlas.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: atlas.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    Text(
                      customer.telepon.isNotEmpty
                          ? customer.telepon
                          : 'Rincian piutang & cicilan',
                      style: AppTheme.monoStyle.copyWith(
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
          child: asyncDetail.when(
            loading: () => Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: atlas.accentBlue,
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyErrorView(
                title: 'Gagal Memuat Rincian Piutang',
                message: err.toString(),
                isError: true,
                onRetry: () =>
                    ref.invalidate(_customerDebtDetailProvider(customer.id)),
              ),
            ),
            data: (detail) => ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                // Ringkasan Saldo
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: atlas.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: atlas.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL SISA PIUTANG',
                        style: AppTheme.sectionLabel(atlas),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRupiah(detail.saldoPelanggan),
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: detail.saldoPelanggan > 0
                              ? atlas.warning
                              : atlas.success,
                        ),
                      ),
                      if (customer.alamat.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          customer.alamat,
                          style: TextStyle(
                            fontSize: 12,
                            color: atlas.textSecondary,
                          ),
                        ),
                      ],
                      if (detail.saldoDiLuarNota.abs() >= 1) ...[
                        Divider(height: 18, color: atlas.borderSubtle),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Saldo di luar nota (saldo awal / retur)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: atlas.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              formatRupiah(detail.saldoDiLuarNota),
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: atlas.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                Text(
                  'NOTA BELUM LUNAS (${detail.unpaidTransactions.length})',
                  style: AppTheme.sectionLabel(atlas),
                ),
                const SizedBox(height: 8),
                if (detail.unpaidTransactions.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: atlas.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: Text(
                      'Tidak ada nota penjualan belum lunas.',
                      style: TextStyle(
                        fontSize: 12,
                        color: atlas.textSecondary,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: atlas.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: detail.unpaidTransactions.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: atlas.borderSubtle),
                      itemBuilder: (context, index) {
                        final tx = detail.unpaidTransactions[index];
                        return InkWell(
                          onTap: tx.id.isEmpty
                              ? null
                              : () => showTransactionDetailSheet(
                                    context,
                                    transactionId: tx.id,
                                  ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                        '${formatDateTime(tx.tanggal)} · @${tx.kasir}',
                                        style: AppTheme.monoStyle.copyWith(
                                          fontSize: 10,
                                          color: atlas.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Sisa ${formatRupiah(tx.totalPiutang)}',
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: atlas.warning,
                                      ),
                                    ),
                                    Text(
                                      'Total ${formatRupiah(tx.totalPenjualan)}',
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 10,
                                        color: atlas.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: atlas.textMuted,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 18),
                Text(
                  'RIWAYAT CICILAN (${detail.repayments.length})',
                  style: AppTheme.sectionLabel(atlas),
                ),
                const SizedBox(height: 8),
                if (detail.repayments.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: atlas.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: Text(
                      'Belum ada catatan pembayaran cicilan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: atlas.textSecondary,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: atlas.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: detail.repayments.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: atlas.borderSubtle),
                      itemBuilder: (context, index) {
                        final rep = detail.repayments[index];
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      rep.nomorBukti,
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: atlas.textPrimary,
                                      ),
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
                              const SizedBox(height: 4),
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
                                      'Sisa ${formatRupiah(rep.sisaSebelumnya)} → ${formatRupiah(rep.sisaSekarang)}',
                                      textAlign: TextAlign.right,
                                      style: AppTheme.monoStyle.copyWith(
                                        fontSize: 10,
                                        color: atlas.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${formatDateTime(rep.createdAt)} · @${rep.kasir}${rep.keterangan.isNotEmpty ? ' · ${rep.keterangan}' : ''}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: atlas.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
