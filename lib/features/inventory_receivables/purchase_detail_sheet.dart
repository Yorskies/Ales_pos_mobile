import 'package:flutter/material.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';

Future<void> showPurchaseDetailSheet(
  BuildContext context, {
  required PurchaseRecord purchase,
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
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => _PurchaseDetailContent(
        purchase: purchase,
        scrollController: scrollController,
      ),
    ),
  );
}

class _PurchaseDetailContent extends StatelessWidget {
  const _PurchaseDetailContent({
    required this.purchase,
    required this.scrollController,
  });

  final PurchaseRecord purchase;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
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
                  Icons.local_shipping_outlined,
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
                      'Detail Pembelian',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    Text(
                      purchase.nomorFaktur,
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 11,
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
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            children: [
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            purchase.namaSupplier,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: atlas.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          formatRupiah(purchase.totalPembelian),
                          style: AppTheme.monoStyle.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: atlas.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${formatDateTime(purchase.tanggal)} · @${purchase.kasir}',
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 11,
                        color: atlas.textMuted,
                      ),
                    ),
                    if (purchase.invoiceAsli.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Invoice Supplier: ${purchase.invoiceAsli}',
                        style: AppTheme.monoStyle.copyWith(
                          fontSize: 11,
                          color: atlas.textSecondary,
                        ),
                      ),
                    ],
                    if (purchase.keterangan.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        purchase.keterangan,
                        style: TextStyle(
                          fontSize: 11,
                          color: atlas.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'BARANG MASUK (${purchase.items.length})',
                style: AppTheme.sectionLabel(atlas),
              ),
              const SizedBox(height: 8),
              if (purchase.items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: atlas.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: atlas.border),
                  ),
                  child: Text(
                    'Tidak ada rincian barang pada faktur pembelian ini.',
                    style: TextStyle(fontSize: 12, color: atlas.textSecondary),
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
                    itemCount: purchase.items.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: atlas.borderSubtle),
                    itemBuilder: (_, index) {
                      final item = purchase.items[index];
                      return Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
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
                                      fontWeight: FontWeight.w600,
                                      color: atlas.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${formatQty(item.jumlah)} ${item.satuan} × ${formatRupiah(item.hargaBeliSatuan)}',
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 11,
                                      color: atlas.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatRupiah(item.totalHargaBeli),
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: atlas.textPrimary,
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
      ],
    );
  }
}
