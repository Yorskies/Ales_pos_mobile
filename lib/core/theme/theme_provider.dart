import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_pos/features/auth/auth_provider.dart';

/// Mengikuti default website (`useThemeStore.js`): default mode gelap (ATLAS style),
/// dengan toggle dark/light yang tersimpan di perangkat.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _loaded = false;

  @override
  ThemeMode build() {
    if (!_loaded) {
      _loaded = true;
      Future.microtask(_loadSavedTheme);
    }
    return ThemeMode.dark;
  }

  Future<void> _loadSavedTheme() async {
    final saved = await ref.read(secureStorageProvider).readThemeMode();
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    }
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await ref
        .read(secureStorageProvider)
        .saveThemeMode(next == ThemeMode.dark ? 'dark' : 'light');
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
