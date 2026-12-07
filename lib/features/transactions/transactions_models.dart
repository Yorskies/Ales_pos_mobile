import 'package:mobile_pos/core/utils/formatters.dart';

class ItemPreviewLine {
  const ItemPreviewLine({
    required this.nama,
    required this.kode,
    required this.jumlah,
    required this.satuan,
    this.tipe,
    this.cocok = false,
  });

  final String nama;
  final String kode;
  final double jumlah;
  final String satuan;
  final String? tipe;
  final bool cocok;

  factory ItemPreviewLine.fromJson(Map<String, dynamic> json) {
    return ItemPreviewLine(
      nama: json['nama']?.toString() ?? '-',
      kode: json['kode']?.toString() ?? '',
      jumlah: asDouble(json['jumlah']),
      satuan: json['satuan']?.toString() ?? '',
      tipe: json['tipe']?.toString(),
      cocok: json['cocok'] == true,
    );
  }
}

class ItemPreview {
  const ItemPreview({
    required this.lines,
    required this.totalLines,
    required this.hiddenCount,
  });

  final List<ItemPreviewLine> lines;
  final int totalLines;
  final int hiddenCount;

  factory ItemPreview.fromJson(Map<String, dynamic> json) {
    final rawLines = (json['lines'] as List?) ?? const [];
    return ItemPreview(
      lines: rawLines
          .whereType<Map>()
          .map((e) => ItemPreviewLine.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      totalLines: asInt(json['total_lines']),
      hiddenCount: asInt(json['hidden_count']),
    );
  }
}

class TransactionRow {
  const TransactionRow({
    required this.id,
    required this.nomorFaktur,
    required this.tanggal,
    required this.namaCustomer,
    required this.kasir,
    required this.totalPenjualan,
    required this.totalPiutang,
    required this.isCash,
    required this.profit,
    this.metodeBayar = 'Tunai',
    this.noReferensi = '',
    this.itemPreview,
  });

  final String id;
  final String nomorFaktur;
  final String tanggal;
  final String namaCustomer;
  final String kasir;
  final double totalPenjualan;
  final double totalPiutang;
  final bool isCash;
  final double profit;
  final String metodeBayar;
  final String noReferensi;
  final ItemPreview? itemPreview;

  bool get isLunas => !isCash && totalPiutang <= 0;
  String get tipeLabel => isCash ? 'Tunai' : 'Piutang';
  double get marginPct =>
      totalPenjualan > 0 ? (profit / totalPenjualan) * 100 : 0;

  factory TransactionRow.fromJson(Map<String, dynamic> json) {
    final rawPreview = json['item_preview'];
    final rawMetode = json['MetodeBayar']?.toString().trim();
    return TransactionRow(
      id: json['ID_Penjualan']?.toString() ?? '',
      nomorFaktur: json['NomorFaktur']?.toString() ?? '-',
      tanggal: (json['Tanggal'] ?? json['UpdateTerakhir'])?.toString() ?? '',
      namaCustomer: (json['NamaCustomer']?.toString().trim().isNotEmpty ?? false)
          ? json['NamaCustomer'].toString().trim()
          : 'UMUM',
      kasir: (json['Usern']?.toString().trim().isNotEmpty ?? false)
          ? json['Usern'].toString().trim()
          : 'sistem',
      totalPenjualan: asDouble(json['TotalPenjualan']),
      totalPiutang: asDouble(json['TotalPiutang']),
      isCash: json['Cash']?.toString().trim() == '1',
      profit: asDouble(json['Profit']),
      metodeBayar:
          (rawMetode != null && rawMetode.isNotEmpty) ? rawMetode : 'Tunai',
      noReferensi: json['NoReferensi']?.toString().trim() ?? '',
      itemPreview: rawPreview is Map
          ? ItemPreview.fromJson(Map<String, dynamic>.from(rawPreview))
          : null,
    );
  }
}

class ReturnRow {
  const ReturnRow({
    required this.id,
    required this.nomorRetur,
    required this.tanggal,
    required this.namaCustomer,
    required this.kasir,
    required this.totalNilaiRetur,
    required this.totalNilaiPengganti,
    required this.metodePenyelesaian,
    required this.keterangan,
    this.itemPreview,
  });

  final String id;
  final String nomorRetur;
  final String tanggal;
  final String namaCustomer;
  final String kasir;
  final double totalNilaiRetur;
  final double totalNilaiPengganti;
  final String metodePenyelesaian;
  final String keterangan;
  final ItemPreview? itemPreview;

  factory ReturnRow.fromJson(Map<String, dynamic> json) {
    final rawPreview = json['item_preview'];
    return ReturnRow(
      id: json['ID_Retur']?.toString() ?? '',
      nomorRetur: json['NomorRetur']?.toString() ?? '-',
      tanggal: json['Tanggal']?.toString() ?? '',
      namaCustomer: (json['NamaCustomer']?.toString().trim().isNotEmpty ?? false)
          ? json['NamaCustomer'].toString().trim()
          : 'UMUM',
      kasir: (json['Kasir']?.toString().trim().isNotEmpty ?? false)
          ? json['Kasir'].toString().trim()
          : '-',
      totalNilaiRetur: asDouble(json['TotalNilaiRetur']),
      totalNilaiPengganti: asDouble(json['TotalNilaiPengganti']),
      metodePenyelesaian: json['MetodePenyelesaian']?.toString().trim() ?? '-',
      keterangan: json['Keterangan']?.toString().trim() ?? '',
      itemPreview: rawPreview is Map
          ? ItemPreview.fromJson(Map<String, dynamic>.from(rawPreview))
          : null,
    );
  }
}

class ReturnDetailItem {
  const ReturnDetailItem({
    required this.kodeItem,
    required this.namaItem,
    required this.jumlah,
    required this.satuan,
    required this.hargaSatuan,
    required this.subtotal,
    required this.tipe,
  });

  final String kodeItem;
  final String namaItem;
  final double jumlah;
  final String satuan;
  final double hargaSatuan;
  final double subtotal;
  final String tipe;

  bool get isReturned => tipe == 'Returned';

  factory ReturnDetailItem.fromJson(Map<String, dynamic> json) {
    final qty = asDouble(json['Jumlah']);
    final price = asDouble(json['HargaSatuan'] ?? json['HargaJualSatuan']);
    final sub = asDouble(json['Subtotal'] ?? json['TotalHargaJual']);
    return ReturnDetailItem(
      kodeItem: json['KodeItem']?.toString() ?? '',
      namaItem: json['NamaItem']?.toString() ?? '(item dihapus)',
      jumlah: qty,
      satuan: json['Satuan']?.toString() ?? '',
      hargaSatuan: price,
      subtotal: sub != 0 ? sub : qty * price,
      tipe: json['Tipe']?.toString() ?? 'Returned',
    );
  }
}

class ReturnDetail {
  const ReturnDetail({
    required this.header,
    required this.items,
  });

  final ReturnRow header;
  final List<ReturnDetailItem> items;

  factory ReturnDetail.fromJson(Map<String, dynamic> json) {
    final rawHeader = json['header'];
    final rawItems = (json['items'] as List?) ?? const [];
    return ReturnDetail(
      header: ReturnRow.fromJson(
        rawHeader is Map
            ? Map<String, dynamic>.from(rawHeader)
            : const <String, dynamic>{},
      ),
      items: rawItems
          .whereType<Map>()
          .map((e) => ReturnDetailItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class AuditDiffRow {
  const AuditDiffRow({
    required this.path,
    required this.before,
    required this.after,
    required this.changed,
  });

  final String path;
  final String? before;
  final String? after;
  final bool changed;
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.username,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.entityLabel,
    required this.before,
    required this.after,
    required this.ipAddress,
    required this.createdAt,
  });

  final int id;
  final String username;
  final String action;
  final String entityType;
  final String entityId;
  final String entityLabel;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final String ipAddress;
  final String createdAt;

  String get actionLabel => auditActionLabels[action] ?? action;
  String get entityTypeLabel => auditEntityLabels[entityType] ?? entityType;

  List<AuditDiffRow> computeDiff() => diffAuditValues(before, after, action);

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    return AuditLogEntry(
      id: asInt(json['id']),
      username: json['username']?.toString().trim().isNotEmpty == true
          ? json['username'].toString().trim()
          : 'sistem',
      action: json['action']?.toString() ?? '',
      entityType: json['entity_type']?.toString() ?? '',
      entityId: json['entity_id']?.toString() ?? '',
      entityLabel: json['entity_label']?.toString() ?? '-',
      before: json['before'] is Map
          ? Map<String, dynamic>.from(json['before'] as Map)
          : null,
      after: json['after'] is Map
          ? Map<String, dynamic>.from(json['after'] as Map)
          : null,
      ipAddress: json['ip_address']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

const Map<String, String> auditEntityLabels = {
  'penjualan': 'Transaksi Penjualan',
  'pembelian': 'Pembelian',
  'item': 'Barang',
  'pelanggan': 'Pelanggan',
  'supplier': 'Supplier',
  'retur': 'Retur / Tukar',
  'piutang': 'Pelunasan Piutang',
  'tutup_kasir': 'Tutup Kasir',
  'user': 'Pengguna',
};

const Map<String, String> auditActionLabels = {
  'create': 'Dibuat',
  'update': 'Diubah',
  'delete': 'Dihapus',
  'repay': 'Pelunasan',
  'reset_password': 'Reset Sandi',
};

/// Ratakan objek/array bersarang menjadi path datar seperti `frontend-pos/src/utils/auditLog.js`.
Map<String, String?> flattenAuditValue(
  dynamic value, {
  String prefix = '',
  Map<String, String?>? out,
}) {
  final result = out ?? <String, String?>{};
  if (value == null) {
    if (prefix.isNotEmpty) result[prefix] = null;
    return result;
  }
  if (value is List) {
    if (value.isEmpty && prefix.isNotEmpty) {
      result[prefix] = '(kosong)';
    } else {
      for (var i = 0; i < value.length; i++) {
        flattenAuditValue(value[i], prefix: '$prefix[${i + 1}]', out: result);
      }
    }
    return result;
  }
  if (value is Map) {
    for (final entry in value.entries) {
      final key = entry.key.toString();
      final nextPrefix = prefix.isEmpty ? key : '$prefix.$key';
      flattenAuditValue(entry.value, prefix: nextPrefix, out: result);
    }
    return result;
  }
  result[prefix] = value.toString();
  return result;
}

/// Menghasilkan baris perubahan antara `before` dan `after`.
/// Untuk aksi `update`, hanya field yang nilainya berubah yang dikembalikan.
List<AuditDiffRow> diffAuditValues(
  Map<String, dynamic>? before,
  Map<String, dynamic>? after,
  String action,
) {
  final b = before != null ? flattenAuditValue(before) : <String, String?>{};
  final a = after != null ? flattenAuditValue(after) : <String, String?>{};

  final paths = <String>{...b.keys, ...a.keys};
  final rows = paths.map((path) {
    final beforeVal = b[path];
    final afterVal = a[path];
    return AuditDiffRow(
      path: path,
      before: beforeVal,
      after: afterVal,
      changed: beforeVal != afterVal,
    );
  }).toList();

  return action == 'update' ? rows.where((r) => r.changed).toList() : rows;
}
