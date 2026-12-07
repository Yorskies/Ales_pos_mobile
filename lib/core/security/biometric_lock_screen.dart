import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/security/app_lock_provider.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

class BiometricLockScreen extends ConsumerStatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  ConsumerState<BiometricLockScreen> createState() =>
      _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(appLockProvider.notifier).unlock();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(appLockProvider);
    final atlas = AtlasColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: atlas.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: atlas.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/images/logo.png', width: 52, height: 52),
                    const SizedBox(height: 16),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: atlas.accentBlue.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: atlas.accentBlue.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.fingerprint_rounded,
                        size: 30,
                        color: atlas.accentBlue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Aplikasi Terkunci',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: atlas.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Verifikasi sidik jari, wajah, atau PIN perangkat untuk mengakses data POS_ALES Monitor.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: atlas.textSecondary,
                      ),
                    ),
                    if (lock.errorMessage != null &&
                        lock.errorMessage!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: atlas.danger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: atlas.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          lock.errorMessage!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: atlas.danger),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: lock.isAuthenticating
                            ? null
                            : () => ref.read(appLockProvider.notifier).unlock(),
                        icon: lock.isAuthenticating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.lock_open_rounded, size: 18),
                        label: Text(
                          lock.isAuthenticating
                              ? 'Memverifikasi...'
                              : 'Buka Kunci',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: lock.isAuthenticating
                          ? null
                          : () => ref.read(authProvider.notifier).logout(),
                      child: const Text('Keluar / Ganti Akun'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
