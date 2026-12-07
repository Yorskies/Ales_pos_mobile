import 'package:flutter/material.dart';

/// Token warna ATLAS yang diselaraskan 1:1 dengan UI website (`frontend-pos`).
class AtlasColors extends ThemeExtension<AtlasColors> {
  const AtlasColors({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.inputFill,
    required this.border,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentBlue,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color inputFill;
  final Color border;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentBlue;
  final Color success;
  final Color warning;
  final Color danger;

  static const dark = AtlasColors(
    canvas: Color(0xFF000000), // bg-black
    surface: Color(0xFF0A0A0A), // bg-[#0a0a0a]
    surfaceSubtle: Color(0xFF050505), // bg-[#050505]
    inputFill: Color(0xFF000000), // bg-black
    border: Color(0xFF262626), // border-neutral-800
    borderSubtle: Color(0xFF171717), // border-neutral-900
    textPrimary: Color(0xFFFFFFFF), // text-white
    textSecondary: Color(0xFFA3A3A3), // text-neutral-400
    textMuted: Color(0xFF737373), // text-neutral-500
    accentBlue: Color(0xFF60A5FA), // text-blue-400
    success: Color(0xFF22C55E), // green-500
    warning: Color(0xFFEAB308), // yellow-500
    danger: Color(0xFFF87171), // red-400
  );

  static const light = AtlasColors(
    canvas: Color(0xFFF8FAFC), // bg-slate-50
    surface: Color(0xFFFFFFFF), // bg-white
    surfaceSubtle: Color(0xFFF8FAFC), // bg-slate-50
    inputFill: Color(0xFFF8FAFC), // bg-slate-50
    border: Color(0xFFE2E8F0), // border-slate-200
    borderSubtle: Color(0xFFF1F5F9), // border-slate-100
    textPrimary: Color(0xFF0F172A), // text-slate-900
    textSecondary: Color(0xFF64748B), // text-slate-500
    textMuted: Color(0xFF94A3B8), // text-slate-400
    accentBlue: Color(0xFF2563EB), // text-blue-600
    success: Color(0xFF16A34A), // green-600
    warning: Color(0xFFCA8A04), // yellow-600
    danger: Color(0xFFDC2626), // red-600
  );

  static AtlasColors of(BuildContext context) {
    return Theme.of(context).extension<AtlasColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  AtlasColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? inputFill,
    Color? border,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accentBlue,
    Color? success,
    Color? warning,
    Color? danger,
  }) {
    return AtlasColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      inputFill: inputFill ?? this.inputFill,
      border: border ?? this.border,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accentBlue: accentBlue ?? this.accentBlue,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
    );
  }

  @override
  AtlasColors lerp(covariant ThemeExtension<AtlasColors>? other, double t) {
    if (other is! AtlasColors) return this;
    return AtlasColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

class AppTheme {
  static const TextStyle monoStyle = TextStyle(
    fontFamily: 'monospace',
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle sectionLabel(AtlasColors c) => TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: c.textSecondary,
      );

  static ThemeData dark() => _build(Brightness.dark, AtlasColors.dark);

  static ThemeData light() => _build(Brightness.light, AtlasColors.light);

  static ThemeData _build(Brightness brightness, AtlasColors c) {
    final isDark = brightness == Brightness.dark;
    const focusBlue = Color(0xFF3B82F6); // blue-500

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? Colors.white : const Color(0xFF0F172A),
      onPrimary: isDark ? Colors.black : Colors.white,
      secondary: c.accentBlue,
      onSecondary: isDark ? Colors.black : Colors.white,
      error: c.danger,
      onError: Colors.white,
      errorContainer: isDark
          ? const Color(0xFF450A0A) // red-950
          : const Color(0xFFFEF2F2), // red-50
      onErrorContainer: c.danger,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      outline: c.border,
      outlineVariant: c.borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.canvas,
      extensions: [c],
      dividerTheme: DividerThemeData(
        color: c.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? c.canvas : c.surface,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        shape: Border(bottom: BorderSide(color: c.borderSubtle)),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: c.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.inputFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        hintStyle: TextStyle(color: c.textMuted, fontSize: 14),
        prefixIconColor: c.textMuted,
        suffixIconColor: c.textMuted,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: focusBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.danger, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
          foregroundColor: isDark ? Colors.black : Colors.white,
          disabledBackgroundColor: c.border,
          disabledForegroundColor: c.textMuted,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accentBlue,
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? c.canvas : c.surface,
        elevation: 0,
        height: 66,
        indicatorColor: c.accentBlue.withValues(alpha: isDark ? 0.16 : 0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 21,
            color: selected ? c.accentBlue : c.textSecondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? c.accentBlue : c.textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF171717) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

/// Badge/pill kecil khas ATLAS (latar transparan berwarna + border 1px + teks uppercase).
class AtlasBadge extends StatelessWidget {
  const AtlasBadge({
    super.key,
    required this.label,
    required this.color,
    this.mono = false,
  });

  final String label;
  final Color color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: (mono ? AppTheme.monoStyle : const TextStyle()).copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}
