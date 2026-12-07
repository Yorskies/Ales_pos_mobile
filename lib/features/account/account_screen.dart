import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/security/app_lock_provider.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/theme/theme_provider.dart';
import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

class _AccountOverview {
  const _AccountOverview({this.store, this.sync});

  final StoreProfile? store;
  final SyncStatus? sync;
}

final _accountOverviewProvider =
    FutureProvider.autoDispose<_AccountOverview>((ref) async {
  final repo = ref.watch(authRepositoryProvider);

  final results = await Future.wait<Object?>([
    repo
        .fetchStoreProfile()
        .then<StoreProfile?>((v) => v, onError: (_) => null),
    repo.fetchSyncStatus().then<SyncStatus?>((v) => v, onError: (_) => null),
  ]);

  return _AccountOverview(
    store: results[0] as StoreProfile?,
    sync: results[1] as SyncStatus?,
  );
});

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _showEditServerDialog(
    BuildContext context,
    WidgetRef ref,
    String currentUrl,
  ) async {
    final controller = TextEditingController(text: currentUrl);
    final formKey = GlobalKey<FormState>();
    final atlas = AtlasColors.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Alamat Server VPS'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('URL SERVER', style: AppTheme.sectionLabel(atlas)),
              const SizedBox(height: 8),
              TextFormField(
                controller: controller,
                keyboardType: TextInputType.url,
                style: AppTheme.monoStyle.copyWith(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'https://monitor.astpos.online',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Alamat server wajib diisi';
                  }
                  if (AppConfig.normalizeBaseUrl(value) == null) {
                    return 'Format URL tidak valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Jika alamat berubah, Anda akan diminta login ulang.',
                style: TextStyle(fontSize: 12, color: atlas.textSecondary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final error =
          await ref.read(authProvider.notifier).updateBaseUrl(controller.text);
      if (context.mounted) {
        if (error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        } else if (ref.read(authProvider).status != AuthStatus.authenticated) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    }
    controller.dispose();
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final atlas = AtlasColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: atlas.danger.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: atlas.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(Icons.logout, color: atlas.danger, size: 26),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Keluar Sistem?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: atlas.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Token sesi akan dihapus dari perangkat ini dan Anda harus masuk kembali.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: atlas.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: atlas.surfaceSubtle,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
                border: Border(top: BorderSide(color: atlas.borderSubtle)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.logout, size: 16),
                      label: const Text('Ya, Keluar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final lock = ref.watch(appLockProvider);
    final themeMode = ref.watch(themeModeProvider);
    final overviewAsync = ref.watch(_accountOverviewProvider);
    final atlas = AtlasColors.of(context);
    final user = auth.user;
    final isDark = themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Akun & Pengaturan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: atlas.accentBlue,
        onRefresh: () => ref.refresh(_accountOverviewProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _AtlasCard(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: atlas.accentBlue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: atlas.accentBlue.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.admin_panel_settings_outlined,
                      color: atlas.accentBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Admin',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: atlas.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${user?.username ?? '-'}',
                          style: AppTheme.monoStyle.copyWith(
                            fontSize: 12,
                            color: atlas.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AtlasBadge(
                    label: 'ADMIN',
                    color: atlas.accentBlue,
                    mono: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            overviewAsync.when(
              loading: () => _AtlasCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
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
                ),
              ),
              error: (_, _) => const SizedBox.shrink(),
              data: (overview) => Column(
                children: [
                  if (overview.store != null) ...[
                    _AtlasCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PROFIL TOKO',
                            style: AppTheme.sectionLabel(atlas),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            overview.store!.storeName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: atlas.textPrimary,
                            ),
                          ),
                          if (overview.store!.storeTagline.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              overview.store!.storeTagline,
                              style: TextStyle(
                                fontSize: 12,
                                color: atlas.textSecondary,
                              ),
                            ),
                          ],
                          if (overview.store!.storeAddress.isNotEmpty ||
                              overview.store!.storePhone.isNotEmpty) ...[
                            Divider(height: 20, color: atlas.borderSubtle),
                            if (overview.store!.storeAddress.isNotEmpty)
                              _InfoRow(
                                label: 'Alamat',
                                value: overview.store!.storeAddress,
                              ),
                            if (overview.store!.storePhone.isNotEmpty)
                              _InfoRow(
                                label: 'Telepon',
                                value: overview.store!.storePhone,
                                mono: true,
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (overview.sync != null) ...[
                    _AtlasCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'STATUS SINKRONISASI',
                                style: AppTheme.sectionLabel(atlas),
                              ),
                              const Spacer(),
                              AtlasBadge(
                                label: overview.sync!.isCloudMirror
                                    ? 'CLOUD MIRROR'
                                    : 'SERVER TOKO',
                                color: atlas.accentBlue,
                                mono: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _InfoRow(
                            label: 'Data per',
                            value: formatDateTime(overview.sync!.waktu),
                            mono: true,
                          ),
                          _InfoRow(
                            label: 'Status',
                            value: overview.sync!.terlambat
                                ? 'Terlambat sinkron'
                                : (overview.sync!.aktif
                                    ? 'Sinkron aktif'
                                    : 'Tidak aktif'),
                            valueColor: overview.sync!.terlambat
                                ? atlas.danger
                                : (overview.sync!.aktif
                                    ? atlas.success
                                    : atlas.warning),
                          ),
                          if (overview.sync!.galat != null &&
                              overview.sync!.galat!.isNotEmpty)
                            _InfoRow(
                              label: 'Galat',
                              value: overview.sync!.galat!,
                              valueColor: atlas.danger,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),

            _AtlasCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PREFERENSI & SERVER', style: AppTheme.sectionLabel(atlas)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        isDark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        size: 18,
                        color: atlas.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tema Tampilan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: atlas.textPrimary,
                              ),
                            ),
                            Text(
                              isDark ? 'Mode Gelap (ATLAS)' : 'Mode Terang (Slate)',
                              style: TextStyle(
                                fontSize: 11,
                                color: atlas.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isDark,
                        activeThumbColor: atlas.accentBlue,
                        onChanged: (_) =>
                            ref.read(themeModeProvider.notifier).toggle(),
                      ),
                    ],
                  ),
                  Divider(height: 20, color: atlas.borderSubtle),
                  Row(
                    children: [
                      Icon(
                        Icons.fingerprint_rounded,
                        size: 18,
                        color: atlas.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kunci Biometrik',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: atlas.textPrimary,
                              ),
                            ),
                            Text(
                              !lock.supported
                                  ? 'Tidak didukung di perangkat ini'
                                  : (lock.enabled
                                      ? 'Aktif (sidik jari / PIN perangkat)'
                                      : 'Kunci otomatis saat aplikasi ditutup'),
                              style: TextStyle(
                                fontSize: 11,
                                color: atlas.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: lock.enabled,
                        activeThumbColor: atlas.accentBlue,
                        onChanged: (!lock.supported || lock.isAuthenticating)
                            ? null
                            : (next) async {
                                final err = await ref
                                    .read(appLockProvider.notifier)
                                    .setEnabled(next);
                                if (context.mounted && err != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(err)),
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                  Divider(height: 20, color: atlas.borderSubtle),
                  Row(
                    children: [
                      Icon(
                        Icons.dns_outlined,
                        size: 18,
                        color: atlas.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Server VPS',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: atlas.textPrimary,
                              ),
                            ),
                            Text(
                              auth.baseUrl.isEmpty ? '-' : auth.baseUrl,
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 11,
                                color: atlas.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            _showEditServerDialog(context, ref, auth.baseUrl),
                        child: const Text('Ubah'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: auth.isSubmitting
                  ? null
                  : () => _confirmLogout(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: atlas.danger,
                side: BorderSide(color: atlas.danger.withValues(alpha: 0.45)),
                backgroundColor: atlas.danger.withValues(alpha: 0.08),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AtlasCard extends StatelessWidget {
  const _AtlasCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: atlas.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: atlas.border),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.mono = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: atlas.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: (mono ? AppTheme.monoStyle : const TextStyle()).copyWith(
                fontSize: 12,
                color: valueColor ?? atlas.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
