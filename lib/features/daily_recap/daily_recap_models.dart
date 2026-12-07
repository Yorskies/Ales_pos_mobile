import 'package:mobile_pos/core/utils/formatters.dart';

class DailyRecapSummary {
  const DailyRecapSummary({
    required this.transaksi,
    required this.omzetNota,
    required this.piutangBaru,
    required this.notaDiubah,
  });

  final int transaksi;
  final double omzetNota;
  final double piutangBaru;
  final int notaDiubah;

  factory DailyRecapSummary.fromJson(Map<String, dynamic> json) {
    return DailyRecapSummary(
      transaksi: asInt(json['transaksi']),
      omzetNota: asDouble(json['omzet_nota']),
      piutangBaru: asDouble(json['piutang_baru']),
      notaDiubah: asInt(json['nota_diubah']),
    );
  }
}

class DailyRecapMethodRow {
  const DailyRecapMethodRow({
    required this.metode,
    required this.penjualan,
    required this.pelunasan,
    required this.tukarTambah,
    required this.returKeluar,
    required this.bersih,
  });

  final String metode;
  final double penjualan;
  final double pelunasan;
  final double tukarTambah;
  final double returKeluar;
  final double bersih;

  factory DailyRecapMethodRow.fromJson(
    Map<String, dynamic> json, {
    String fallbackMetode = 'Total',
  }) {
    return DailyRecapMethodRow(
      metode: json['metode']?.toString() ?? fallbackMetode,
      penjualan: asDouble(json['penjualan']),
      pelunasan: asDouble(json['pelunasan']),
      tukarTambah: asDouble(json['tukar_tambah']),
      returKeluar: asDouble(json['retur_keluar']),
      bersih: asDouble(json['bersih']),
    );
  }
}

class DailyRecapCashierRow {
  const DailyRecapCashierRow({
    required this.kasir,
    required this.transaksi,
    required this.tunai,
    required this.transfer,
    required this.qris,
    required this.bersih,
  });

  final String kasir;
  final int transaksi;
  final double tunai;
  final double transfer;
  final double qris;
  final double bersih;

  factory DailyRecapCashierRow.fromJson(Map<String, dynamic> json) {
    return DailyRecapCashierRow(
      kasir: json['kasir']?.toString().trim().isNotEmpty == true
          ? json['kasir'].toString().trim()
          : '-',
      transaksi: asInt(json['transaksi']),
      tunai: asDouble(json['Tunai']),
      transfer: asDouble(json['Transfer']),
      qris: asDouble(json['QRIS']),
      bersih: asDouble(json['bersih']),
    );
  }
}

class DailyRecapNonCashItem {
  const DailyRecapNonCashItem({
    required this.sumber,
    required this.id,
    required this.nomor,
    required this.waktu,
    required this.pelanggan,
    required this.kasir,
    required this.metode,
    required this.noReferensi,
    required this.jumlah,
  });

  final String sumber;
  final String id;
  final String nomor;
  final String waktu;
  final String pelanggan;
  final String kasir;
  final String metode;
  final String noReferensi;
  final double jumlah;

  bool get isPenjualan => sumber == 'penjualan';

  factory DailyRecapNonCashItem.fromJson(Map<String, dynamic> json) {
    return DailyRecapNonCashItem(
      sumber: json['sumber']?.toString() ?? 'penjualan',
      id: json['id']?.toString() ?? '',
      nomor: json['nomor']?.toString() ?? '-',
      waktu: json['waktu']?.toString() ?? '',
      pelanggan: json['pelanggan']?.toString().trim().isNotEmpty == true
          ? json['pelanggan'].toString().trim()
          : 'UMUM',
      kasir: json['kasir']?.toString().trim().isNotEmpty == true
          ? json['kasir'].toString().trim()
          : '-',
      metode: json['metode']?.toString() ?? 'Transfer',
      noReferensi: json['no_referensi']?.toString().trim() ?? '',
      jumlah: asDouble(json['jumlah']),
    );
  }
}

class DailyRecapClosing {
  const DailyRecapClosing({
    required this.modalAwal,
    required this.tunaiDihitung,
    required this.tunaiSistem,
    required this.selisih,
    required this.catatan,
    required this.closedBy,
    required this.updatedAt,
    required this.berubahSejakTutup,
  });

  final double modalAwal;
  final double tunaiDihitung;
  final double tunaiSistem;
  final double selisih;
  final String catatan;
  final String closedBy;
  final String updatedAt;
  final bool berubahSejakTutup;

  double get kasSeharusnya => modalAwal + tunaiSistem;

  factory DailyRecapClosing.fromJson(Map<String, dynamic> json) {
    return DailyRecapClosing(
      modalAwal: asDouble(json['modal_awal']),
      tunaiDihitung: asDouble(json['tunai_dihitung']),
      tunaiSistem: asDouble(json['tunai_sistem']),
      selisih: asDouble(json['selisih']),
      catatan: json['catatan']?.toString().trim() ?? '',
      closedBy: json['closed_by']?.toString().trim() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      berubahSejakTutup: json['berubah_sejak_tutup'] == true,
    );
  }
}

class DailyRecapChangeItem {
  const DailyRecapChangeItem({
    required this.aksi,
    required this.nomor,
    required this.oleh,
    required this.waktu,
  });

  final String aksi;
  final String nomor;
  final String oleh;
  final String waktu;

  bool get isDelete => aksi == 'delete';

  factory DailyRecapChangeItem.fromJson(Map<String, dynamic> json) {
    return DailyRecapChangeItem(
      aksi: json['aksi']?.toString() ?? 'update',
      nomor: json['nomor']?.toString() ?? '-',
      oleh: json['oleh']?.toString().trim().isNotEmpty == true
          ? json['oleh'].toString().trim()
          : '-',
      waktu: json['waktu']?.toString() ?? '',
    );
  }
}

class DailyRecapData {
  const DailyRecapData({
    required this.date,
    required this.ringkasan,
    required this.perMetode,
    required this.total,
    required this.perKasir,
    required this.rincianNonTunai,
    required this.penutupan,
    required this.perubahan,
  });

  final String date;
  final DailyRecapSummary ringkasan;
  final List<DailyRecapMethodRow> perMetode;
  final DailyRecapMethodRow total;
  final List<DailyRecapCashierRow> perKasir;
  final List<DailyRecapNonCashItem> rincianNonTunai;
  final DailyRecapClosing? penutupan;
  final List<DailyRecapChangeItem> perubahan;

  factory DailyRecapData.fromJson(Map<String, dynamic> json) {
    final rawRingkasan = json['ringkasan'] is Map
        ? Map<String, dynamic>.from(json['ringkasan'] as Map)
        : const <String, dynamic>{};
    final rawTotal = json['total'] is Map
        ? Map<String, dynamic>.from(json['total'] as Map)
        : const <String, dynamic>{};
    final rawPerMetode = (json['per_metode'] as List?) ?? const [];
    final rawPerKasir = (json['per_kasir'] as List?) ?? const [];
    final rawNonCash = (json['rincian_non_tunai'] as List?) ?? const [];
    final rawPenutupan = json['penutupan'];
    final rawPerubahan = (json['perubahan'] as List?) ?? const [];

    return DailyRecapData(
      date: json['date']?.toString() ?? '',
      ringkasan: DailyRecapSummary.fromJson(rawRingkasan),
      perMetode: rawPerMetode
          .whereType<Map>()
          .map(
            (e) => DailyRecapMethodRow.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      total: DailyRecapMethodRow.fromJson(rawTotal, fallbackMetode: 'Total'),
      perKasir: rawPerKasir
          .whereType<Map>()
          .map(
            (e) => DailyRecapCashierRow.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      rincianNonTunai: rawNonCash
          .whereType<Map>()
          .map(
            (e) => DailyRecapNonCashItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      penutupan: rawPenutupan is Map
          ? DailyRecapClosing.fromJson(Map<String, dynamic>.from(rawPenutupan))
          : null,
      perubahan: rawPerubahan
          .whereType<Map>()
          .map(
            (e) => DailyRecapChangeItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}
