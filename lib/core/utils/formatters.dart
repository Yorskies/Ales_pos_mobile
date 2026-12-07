import 'package:intl/intl.dart';

double asDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  if (value is String) {
    return double.tryParse(value.trim()) ?? fallback;
  }
  return fallback;
}

int asInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt() ?? fallback;
  }
  return fallback;
}

final NumberFormat _rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

String formatRupiah(num value) => _rupiahFormatter.format(value);

/// Format singkat untuk sumbu grafik (`1.500.000` -> `1,5jt`, `250.000` -> `250rb`).
String formatCompactRupiah(num value) {
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';
  if (abs >= 1000000000) {
    return '$sign${_trimDecimal(abs / 1000000000)}M';
  }
  if (abs >= 1000000) {
    return '$sign${_trimDecimal(abs / 1000000)}jt';
  }
  if (abs >= 1000) {
    return '$sign${_trimDecimal(abs / 1000)}rb';
  }
  return '$sign${abs.toInt()}';
}

String _trimDecimal(double v) =>
    v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

class UnitConversion {
  const UnitConversion({required this.satuan, required this.pengali});

  final String satuan;
  final double pengali;

  factory UnitConversion.fromJson(Map<String, dynamic> json) {
    return UnitConversion(
      satuan: json['Satuan']?.toString() ?? '',
      pengali: asDouble(json['Pengali'], fallback: 1),
    );
  }
}

/// Port dari `frontend-pos/src/utils/stockFormatter.js`: `formatMultiUnitStock` & `formatSoldQty`.
String formatMultiUnitQty(double stock, List<UnitConversion> units) {
  final numStock = (stock * 10000).round() / 10000.0;
  if (units.isEmpty) return formatQty(numStock);

  final sorted = [...units]..sort((a, b) => b.pengali.compareTo(a.pengali));
  var remaining = numStock.abs();
  final parts = <String>[];

  for (final u in sorted) {
    if (u.pengali <= 0) continue;
    final qty = ((remaining / u.pengali) + 1e-9).floor();
    if (qty > 0) {
      parts.add('$qty ${u.satuan}');
      remaining = ((remaining - qty * u.pengali) * 10000).round() / 10000.0;
    }
  }

  final smallest = sorted.last;
  if (remaining > 0 && parts.isNotEmpty) {
    parts[parts.length - 1] = '${parts.last} + ${formatQty(remaining)}';
  }

  final sign = numStock < 0 ? '-' : '';
  if (parts.isEmpty) {
    return '$sign${remaining > 0 ? formatQty(remaining) : '0'} ${smallest.satuan}';
  }
  return '$sign${parts.join(' ')}';
}

String formatNumber(num value) =>
    NumberFormat.decimalPattern('id_ID').format(value);

/// Format kuantitas desimal tanpa `.0` berlebih (mis. `2.0` -> `2`, `1.5` -> `1,5`).
String formatQty(double value) {
  if (value == value.truncateToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String formatDateTime(String? raw, {String fallback = '-'}) {
  if (raw == null || raw.trim().isEmpty) return fallback;
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return raw;
  return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(parsed.toLocal());
}

/// Format waktu toko dari `/sync/status` (`"2026-11-26 14:15:00"` -> `"26/11 14:15"`),
/// mempertahankan jam toko seperti `frontend-pos/src/utils/syncStatus.js`.
String formatSyncTimestamp(String? raw) {
  if (raw == null) return '-';
  final s = raw.trim();
  if (s.length >= 16 && s[4] == '-' && s[7] == '-') {
    return '${s.substring(8, 10)}/${s.substring(5, 7)} ${s.substring(11, 16)}';
  }
  return formatDateTime(s);
}

String formatTimeShort(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '-';
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return raw;
  final local = parsed.toLocal();
  final now = DateTime.now();
  final sameDay =
      local.year == now.year && local.month == now.month && local.day == now.day;
  if (sameDay) {
    return DateFormat('HH:mm', 'id_ID').format(local);
  }
  return DateFormat('dd MMM, HH:mm', 'id_ID').format(local);
}
