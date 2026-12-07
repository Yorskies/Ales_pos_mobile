import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';
import 'package:mobile_pos/core/theme/theme_provider.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  late final TextEditingController _serverUrlController;

  bool _obscurePassword = true;
  bool _showServerField = false;

  @override
  void initState() {
    super.initState();
    final initialUrl = ref.read(authProvider).baseUrl;
    _serverUrlController = TextEditingController(text: initialUrl);
    _showServerField = initialUrl.isEmpty;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    await ref.read(authProvider.notifier).login(
          rawBaseUrl: _serverUrlController.text,
          username: _usernameController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final atlas = AtlasColors.of(context);
    final isDark = themeMode == ThemeMode.dark;

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.baseUrl != next.baseUrl &&
          _serverUrlController.text.isEmpty &&
          next.baseUrl.isNotEmpty) {
        _serverUrlController.text = next.baseUrl;
      }
    });

    final hostLabel =
        Uri.tryParse(_serverUrlController.text)?.host ?? _serverUrlController.text;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 12,
              right: 16,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: atlas.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: atlas.border),
                  ),
                  child: Icon(
                    isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    size: 18,
                    color: atlas.textSecondary,
                  ),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    decoration: BoxDecoration(
                      color: atlas.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: atlas.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header Section (meniru LoginPage.jsx)
                          Container(
                            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: atlas.borderSubtle),
                              ),
                            ),
                            child: Column(
                              children: [
                                Image.asset(
                                  'assets/images/logo.png',
                                  width: 72,
                                  height: 72,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'POS_ALES',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                        color: atlas.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AtlasBadge(
                                      label: 'MONITOR',
                                      color: atlas.accentBlue,
                                      mono: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Point of Sales System & Inventory Management',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: atlas.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Form Section
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (auth.errorMessage != null &&
                                    auth.errorMessage!.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: atlas.danger.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color:
                                            atlas.danger.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.warning_amber_rounded,
                                          size: 16,
                                          color: atlas.danger,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            auth.errorMessage!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: atlas.danger,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],

                                if (_showServerField) ...[
                                  Text(
                                    'ALAMAT SERVER VPS',
                                    style: AppTheme.sectionLabel(atlas),
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _serverUrlController,
                                    keyboardType: TextInputType.url,
                                    textInputAction: TextInputAction.next,
                                    style: AppTheme.monoStyle.copyWith(
                                      fontSize: 13,
                                      color: atlas.textPrimary,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'https://monitor.astpos.online',
                                      prefixIcon:
                                          Icon(Icons.dns_outlined, size: 18),
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Alamat server VPS wajib diisi';
                                      }
                                      if (AppConfig.normalizeBaseUrl(value) ==
                                          null) {
                                        return 'Format URL server tidak valid';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                ] else ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: atlas.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: atlas.borderSubtle,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: atlas.success,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            hostLabel,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.monoStyle.copyWith(
                                              fontSize: 12,
                                              color: atlas.textSecondary,
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () => setState(
                                            () => _showServerField = true,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            child: Text(
                                              'Ubah Server',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: atlas.accentBlue,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],

                                Text(
                                  'USERNAME',
                                  style: AppTheme.sectionLabel(atlas),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _usernameController,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: atlas.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'admin',
                                    prefixIcon:
                                        Icon(Icons.person_outline, size: 18),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Username wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                Text(
                                  'PASSWORD',
                                  style: AppTheme.sectionLabel(atlas),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) => _submit(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: atlas.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: '••••••••',
                                    prefixIcon:
                                        const Icon(Icons.key_outlined, size: 18),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Tampilkan password'
                                          : 'Sembunyikan password',
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 18,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Password wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 22),

                                FilledButton(
                                  onPressed: auth.isSubmitting ? null : _submit,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(46),
                                  ),
                                  child: auth.isSubmitting
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              height: 16,
                                              width: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: atlas.textMuted,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            const Text('Authenticating...'),
                                          ],
                                        )
                                      : const Text('Masuk'),
                                ),
                              ],
                            ),
                          ),

                          // Footer Section (meniru LoginPage.jsx)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: atlas.surfaceSubtle,
                              border: Border(
                                top: BorderSide(color: atlas.borderSubtle),
                              ),
                            ),
                            child: Text(
                              'SECURE ENVIRONMENT • ADMIN READ-ONLY',
                              textAlign: TextAlign.center,
                              style: AppTheme.monoStyle.copyWith(
                                fontSize: 10,
                                letterSpacing: 1.4,
                                color: atlas.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
