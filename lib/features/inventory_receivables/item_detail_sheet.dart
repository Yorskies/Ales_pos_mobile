import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_models.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_provider.dart';

final _itemDetailProvider =
    FutureProvider.autoDispose.family<InventoryItem, String>((ref, id) {
  return ref.watch(stockReceivablesRepositoryProvider).fetchItemDetail(id);
});

Future<void> showItemDetailSheet(
  BuildContext context, {
  required String itemId,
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
      builder: (context, scrollController) => _ItemDetailContent(
        itemId: itemId,
        scrollController: scrollController,
      ),
    ),
  );
}

class _ItemDetailContent extends ConsumerWidget {
  const _ItemDetailContent({
    required this.itemId,
    required this.scrollController,
  });

  final String itemId;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncItem = ref.watch(_itemDetailProvider(itemId));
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
                  Icons.inventory_2_outlined,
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
                      'Detail Barang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    Text(
                      'Stok & daftar harga multi-satuan (read-only)',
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
          child: asyncItem.when(
            loading: () => Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: atlas.accentBlue,
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyErrorView(
                title: 'Gagal Memuat Detail Barang',
                message: err.toString(),
                isError: true,
                onRetry: () => ref.invalidate(_itemDetailProvider(itemId)),
              ),
            ),
            data: (item) {
              final stokColor = item.sisaStok <= 0
                  ? atlas.danger
                  : (item.minStok != null && item.sisaStok <= item.minStok!
                      ? atlas.warning
                      : atlas.success);

              return ListView(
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.namaItem,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: atlas.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.kodeItem} · ${item.kategori}',
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 11,
                                      color: atlas.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AtlasBadge(
                              label: item.sisaStok <= 0 ? 'HABIS' : 'AKTIF',
                              color: stokColor,
                              mono: true,
                            ),
                          ],
                        ),
                        Divider(height: 20, color: atlas.borderSubtle),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SISA STOK',
                                    style: AppTheme.sectionLabel(atlas),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    formatMultiUnitQty(
                                      item.sisaStok,
                                      item.units,
                                    ),
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: stokColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item.minStok != null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'MIN. STOK',
                                    style: AppTheme.sectionLabel(atlas),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    formatMultiUnitQty(
                                      item.minStok!,
                                      item.units,
                                    ),
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: atlas.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        if (item.keterangan.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            item.keterangan,
                            style: TextStyle(
                              fontSize: 12,
                              color: atlas.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'SATUAN & HARGA (${item.itemDetails.length})',
                    style: AppTheme.sectionLabel(atlas),
                  ),
                  const SizedBox(height: 8),
                  if (item.itemDetails.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: atlas.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: atlas.border),
                      ),
                      child: Column(
                        children: [
                          _PriceRow(
                            label: 'Harga Modal',
                            value: formatRupiah(item.hargaBeli),
                          ),
                          const SizedBox(height: 6),
                          _PriceRow(
                            label: 'Harga Jual',
                            value: formatRupiah(item.hargaJual),
                            highlight: true,
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final u in item.itemDetails)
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
                                      AtlasBadge(
                                        label: u.satuan.isNotEmpty
                                            ? u.satuan.toUpperCase()
                                            : 'UNIT',
                                        color: atlas.accentBlue,
                                        mono: true,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Pengali ×${formatQty(u.pengali)}',
                                        style: AppTheme.monoStyle.copyWith(
                                          fontSize: 11,
                                          color: atlas.textSecondary,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (u.barcodeNumber.isNotEmpty)
                                        Text(
                                          u.barcodeNumber,
                                          style: AppTheme.monoStyle.copyWith(
                                            fontSize: 10,
                                            color: atlas.textMuted,
                                          ),
                                        ),
                                    ],
                                  ),
                                  Divider(
                                    height: 18,
                                    color: atlas.borderSubtle,
                                  ),
                                  _PriceRow(
                                    label: 'Harga Modal',
                                    value: formatRupiah(u.hargaModal),
                                  ),
                                  const SizedBox(height: 5),
                                  _PriceRow(
                                    label: 'Harga Toko (Level 1)',
                                    value: formatRupiah(u.hargaJual1),
                                    highlight: true,
                                  ),
                                  if (u.hargaJual2 > 0) ...[
                                    const SizedBox(height: 5),
                                    _PriceRow(
                                      label: 'Harga Petani (Level 2)',
                                      value: formatRupiah(u.hargaJual2),
                                      valueColor: atlas.success,
                                    ),
                                  ],
                                ],
                              ),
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
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.highlight = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool highlight;
  final Color? valueColor;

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
            fontSize: highlight ? 13 : 12,
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            color: valueColor ?? atlas.textPrimary,
          ),
        ),
      ],
    );
  }
}
