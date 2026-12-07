import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/security/app_lock_provider.dart';
import 'package:mobile_pos/core/security/biometric_lock_screen.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/theme/theme_provider.dart';
import 'package:mobile_pos/features/account/account_screen.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';
import 'package:mobile_pos/features/auth/login_screen.dart';
import 'package:mobile_pos/features/analytics/analytics_screen.dart';
import 'package:mobile_pos/features/dashboard/home_screen.dart';
import 'package:mobile_pos/features/inventory_receivables/stock_receivables_screen.dart';
import 'package:mobile_pos/features/transactions/transactions_screen.dart';

class PosMonitorApp extends ConsumerStatefulWidget {
  const PosMonitorApp({super.key});

  @override
  ConsumerState<PosMonitorApp> createState() => _PosMonitorAppState();
}

class _PosMonitorAppState extends ConsumerState<PosMonitorApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (ref.read(authProvider).status == AuthStatus.authenticated) {
        ref.read(appLockProvider.notifier).onAppPaused();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final lock = ref.watch(appLockProvider);
    final themeMode = ref.watch(themeModeProvider);

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status == AuthStatus.unauthenticated &&
          next.status == AuthStatus.authenticated) {
        ref.read(appLockProvider.notifier).markUnlockedAfterLogin();
      } else if (next.status == AuthStatus.unauthenticated) {
        ref.read(appLockProvider.notifier).clearLockState();
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });

    final isAuthenticated = auth.status == AuthStatus.authenticated;
    final showLockOverlay = isAuthenticated && lock.initialized && lock.isLocked;

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'POS_ALES Monitor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        if (!showLockOverlay) return child ?? const SizedBox.shrink();
        return Stack(
          children: [
            Offstage(
              offstage: true,
              child: child ?? const SizedBox.shrink(),
            ),
            const Positioned.fill(child: BiometricLockScreen()),
          ],
        );
      },
      home: switch (auth.status) {
        AuthStatus.initializing => const _SplashScreen(),
        AuthStatus.unauthenticated => const LoginScreen(),
        AuthStatus.offlineRetry => _OfflineRetryScreen(
            message: auth.errorMessage ??
                'Tidak dapat terhubung ke server saat memulihkan sesi.',
          ),
        AuthStatus.authenticated =>
          lock.initialized ? const _MainShell() : const _SplashScreen(),
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', width: 56, height: 56),
            const SizedBox(height: 16),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: atlas.accentBlue,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'MEMERIKSA SESI...',
              style: AppTheme.monoStyle.copyWith(
                fontSize: 11,
                letterSpacing: 1.2,
                color: atlas.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineRetryScreen extends ConsumerWidget {
  const _OfflineRetryScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atlas = AtlasColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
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
                  Icon(Icons.cloud_off_outlined, size: 48, color: atlas.danger),
                  const SizedBox(height: 14),
                  Text(
                    'Koneksi Terputus',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: atlas.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: atlas.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () =>
                          ref.read(authProvider.notifier).restoreSession(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Coba Lagi'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => ref.read(authProvider.notifier).logout(),
                    child: const Text('Ganti Akun / Alamat Server'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MainShell extends ConsumerStatefulWidget {
  const _MainShell();

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final themeMode = ref.watch(themeModeProvider);
    final atlas = AtlasColors.of(context);
    final isDark = themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26),
            const SizedBox(width: 10),
            Text(
              'POS_ALES',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: atlas.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'v2.0',
              style: AppTheme.monoStyle.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: atlas.accentBlue,
              ),
            ),
          ],
        ),
        actions: [
          // Toggle Dark/Light seperti TopHeader.jsx
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => ref.read(themeModeProvider.notifier).toggle(),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: atlas.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: atlas.border),
              ),
              child: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                size: 16,
                color: atlas.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AccountScreen(),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: atlas.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: atlas.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 15,
                    color: atlas.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '@${user?.username ?? 'admin'}',
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: atlas.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: switch (_selectedIndex) {
        0 => HomeScreen(
            onOpenStockTab: () => setState(() => _selectedIndex = 3),
          ),
        1 => const TransactionsScreen(),
        2 => const AnalyticsScreen(),
        _ => const StockReceivablesScreen(),
      },
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: atlas.borderSubtle)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Transaksi',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              selectedIcon: Icon(Icons.show_chart_rounded),
              label: 'Analitik',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Stok',
            ),
          ],
        ),
      ),
    );
  }
}
