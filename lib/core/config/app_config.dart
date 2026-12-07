class AppConfig {
  static const String defaultVpsBaseUrl = 'https://monitor.astpos.online/api/v1';
  static const String envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultVpsBaseUrl,
  );

  static String get initialBaseUrl =>
      normalizeBaseUrl(envBaseUrl) ?? defaultVpsBaseUrl;

  /// Menormalisasi input URL server menjadi format `https://domain/api/v1`.
  /// Mengembalikan null jika alamat tidak valid.
  static String? normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final withScheme =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
            ? trimmed
            : 'https://$trimmed';

    final cleaned = withScheme.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(cleaned);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return null;
    }

    if (cleaned.endsWith('/api/v1')) return cleaned;
    if (cleaned.endsWith('/api')) return '$cleaned/v1';
    return '$cleaned/api/v1';
  }
}
