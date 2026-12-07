import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/core/widgets/empty_error_view.dart';
import 'package:mobile_pos/features/transactions/transactions_models.dart';
import 'package:mobile_pos/features/transactions/transactions_provider.dart';

final returnDetailProvider = FutureProvider.autoDispose
    .family<ReturnDetail, String>((ref, id) {
  return ref.watch(transactionsRepositoryProvider).fetchReturnDetail(id);
});

Future<void> showReturnDetailSheet(
  BuildContext context, {
  required String returnId,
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
      initialChildSize: 0.76,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) => _ReturnDetailContent(
        returnId: returnId,
        scrollController: scrollController,
      ),
    ),
  );
}

class _ReturnDetailContent extends ConsumerWidget {
  const _ReturnDetailContent({
    required this.returnId,
    required this.scrollController,
  });

  final String returnId;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(returnDetailProvider(returnId));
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
                  Icons.swap_horiz_rounded,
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
                      'Detail Retur & Tukar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    Text(
                      'Barang diretur masuk dan barang pengganti keluar',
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
                title: 'Gagal Memuat Detail Retur',
                message: err.toString(),
                isError: true,
                onRetry: () => ref.invalidate(returnDetailProvider(returnId)),
              ),
            ),
            data: (detail) {
              final h = detail.header;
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
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NO. RETUR',
                                    style: AppTheme.sectionLabel(atlas),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    h.nomorRetur,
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
                              label: h.metodePenyelesaian.toUpperCase(),
                              color: atlas.accentBlue,
                              mono: true,
                            ),
                          ],
                        ),
                        Divider(height: 20, color: atlas.borderSubtle),
                        Row(
                          children: [
                            Expanded(
                              child: _FieldPair(
                                label: 'WAKTU',
                                value: formatDateTime(h.tanggal),
                                mono: true,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _FieldPair(
                                label: 'KASIR',
                                value: '@${h.kasir}',
                                mono: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _FieldPair(
                          label: 'PELANGGAN',
                          value: h.namaCustomer,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'ITEM RETUR & PENGGANTI (${detail.items.length})',
                    style: AppTheme.sectionLabel(atlas),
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
                                'Tidak ada rincian barang.',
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
                              return Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        AtlasBadge(
                                          label: item.isReturned
                                              ? 'MASUK (RETUR)'
                                              : 'KELUAR (TUKAR)',
                                          color: item.isReturned
                                              ? atlas.danger
                                              : atlas.accentBlue,
                                          mono: true,
                                        ),
                                        const Spacer(),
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
                                    const SizedBox(height: 8),
                                    Text(
                                      item.namaItem,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: atlas.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        if (item.kodeItem.isNotEmpty) ...[
                                          Text(
                                            item.kodeItem,
                                            style: AppTheme.monoStyle.copyWith(
                                              fontSize: 11,
                                              color: atlas.textMuted,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Text(
                                            '${formatQty(item.jumlah)} ${item.satuan} × ${formatRupiah(item.hargaSatuan)}',
                                            textAlign: TextAlign.right,
                                            style: AppTheme.monoStyle.copyWith(
                                              fontSize: 11,
                                              color: atlas.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: atlas.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: atlas.border),
                    ),
                    child: Column(
                      children: [
                        _TotalRow(
                          label: 'Nilai Retur (Masuk)',
                          value: formatRupiah(h.totalNilaiRetur),
                          valueColor: atlas.danger,
                        ),
                        const SizedBox(height: 6),
                        _TotalRow(
                          label: 'Nilai Tukar (Keluar)',
                          value: formatRupiah(h.totalNilaiPengganti),
                          valueColor: atlas.accentBlue,
                        ),
                        if (h.keterangan.isNotEmpty) ...[
                          Divider(height: 18, color: atlas.borderSubtle),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Keterangan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: atlas.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  h.keterangan,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: atlas.textPrimary,
                                  ),
                                ),
                              ),
                            ],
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

class _FieldPair extends StatelessWidget {
  const _FieldPair({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.sectionLabel(atlas)),
        const SizedBox(height: 3),
        Text(
          value,
          style: (mono ? AppTheme.monoStyle : const TextStyle()).copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: atlas.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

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
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
