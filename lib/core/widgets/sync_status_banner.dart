import 'package:flutter/material.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';

enum SyncTone { ok, warn, error }

class SyncDisplayInfo {
  const SyncDisplayInfo({
    required this.tone,
    required this.label,
    required this.description,
  });

  final SyncTone tone;
  final String label;
  final String description;
}

/// Aturan teks dan status sinkronisasi sama dengan `frontend-pos/src/utils/syncStatus.js`.
SyncDisplayInfo? describeSyncStatus(SyncStatus? status) {
  if (status == null || !status.aktif) return null;

  if (status.isCloudMirror) {
    if (status.waktu == null || status.waktu!.trim().isEmpty) {
      return const SyncDisplayInfo(
        tone: SyncTone.warn,
        label: 'Belum ada data toko',
        description:
            'Server pantau ini belum menerima kiriman snapshot dari komputer toko.',
      );
    }
    return SyncDisplayInfo(
      tone: status.terlambat ? SyncTone.warn : SyncTone.ok,
      label: 'Data per ${formatSyncTimestamp(status.waktu)}',
      description: status.terlambat
          ? 'Kiriman dari toko terlambat. Periksa komputer toko dan koneksi internetnya.'
          : 'Server pantau (read-only). Data disalin berkala dari komputer toko.',
    );
  }

  if (status.galat != null && status.galat!.trim().isNotEmpty) {
    return SyncDisplayInfo(
      tone: SyncTone.error,
      label: 'Cloud gagal',
      description: status.waktu != null
          ? '${status.galat} (terakhir ${formatSyncTimestamp(status.waktu)})'
          : status.galat!,
    );
  }

  if (status.waktu == null || status.waktu!.trim().isEmpty) {
    return const SyncDisplayInfo(
      tone: SyncTone.warn,
      label: 'Cloud: menunggu',
      description: 'Belum ada kiriman ke cloud.',
    );
  }

  return SyncDisplayInfo(
    tone: status.terlambat ? SyncTone.warn : SyncTone.ok,
    label: 'Cloud ${formatSyncTimestamp(status.waktu)}',
    description: status.terlambat
        ? 'Sudah lama tidak terkirim. Pastikan scheduler sinkronisasi menyala.'
        : 'Data toko terkirim ke cloud.',
  );
}

class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({
    super.key,
    required this.status,
  });

  final SyncStatus? status;

  @override
  Widget build(BuildContext context) {
    final info = describeSyncStatus(status);
    if (info == null) return const SizedBox.shrink();

    final atlas = AtlasColors.of(context);
    final Color toneColor = switch (info.tone) {
      SyncTone.ok => atlas.success,
      SyncTone.warn => atlas.warning,
      SyncTone.error => atlas.danger,
    };
    final IconData icon = switch (info.tone) {
      SyncTone.ok => Icons.cloud_done_outlined,
      SyncTone.warn => Icons.cloud_sync_outlined,
      SyncTone.error => Icons.cloud_off_outlined,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: toneColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: toneColor.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: toneColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.label,
                  style: AppTheme.monoStyle.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: toneColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  info.description,
                  style: TextStyle(
                    fontSize: 11,
                    color: atlas.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
