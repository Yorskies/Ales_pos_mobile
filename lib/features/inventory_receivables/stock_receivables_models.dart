import 'package:mobile_pos/core/utils/formatters.dart';

class ItemUnitDetail {
  const ItemUnitDetail({
    required this.satuan,
    required this.pengali,
    required this.hargaModal,
    required this.hargaJual1,
    required this.hargaJual2,
    required this.barcodeNumber,
  });

  final String satuan;
  final double pengali;
  final double hargaModal;
  final double hargaJual1;
  final double hargaJual2;
  final String barcodeNumber;

  UnitConversion toConversion() =>
      UnitConversion(satuan: satuan, pengali: pengali);

  factory ItemUnitDetail.fromJson(Map<String, dynamic> json) {
    return ItemUnitDetail(
      satuan: json['Satuan']?.toString() ?? '',
      pengali: asDouble(json['Pengali'], fallback: 1),
      hargaModal: asDouble(json['HargaModal']),
      hargaJual1: asDouble(json['HargaJual1']),
      hargaJual2: asDouble(json['HargaJual2']),
      barcodeNumber: json['BarcodeNumber']?.toString().trim() ?? '',
    );
  }
}

class StockAlertItem {
  const StockAlertItem({
    required this.idItem,
    required this.kodeItem,
    required this.namaItem,
    required this.kategori,
    required this.sisaStok,
    required this.batasEfektif,
    required this.status,
    required this.terjualDasar,
    required this.terakhirTerjual,
    required this.itemDetails,
  });

  final String idItem;
  final String kodeItem;
  final String namaItem;
  final String kategori;
  final double sisaStok;
  final double batasEfektif;
  final String status;
  final double terjualDasar;
  final String? terakhirTerjual;
  final List<ItemUnitDetail> itemDetails;

  bool get isHabis => status == 'habis';
  List<UnitConversion> get units =>
      itemDetails.map((e) => e.toConversion()).toList();

  factory StockAlertItem.fromJson(Map<String, dynamic> json) {
    final rawDetails = (json['item_details'] as List?) ?? const [];
    return StockAlertItem(
      idItem: json['ID_Item']?.toString() ?? '',
      kodeItem: json['KodeItem']?.toString() ?? '',
      namaItem: json['NamaItem']?.toString() ?? '-',
      kategori: json['NamaKategori']?.toString().trim().isNotEmpty == true
          ? json['NamaKategori'].toString().trim()
          : 'Tanpa Kategori',
      sisaStok: asDouble(json['SisaStok']),
      batasEfektif: asDouble(json['batas_efektif']),
      status: json['status']?.toString() ?? 'menipis',
      terjualDasar: asDouble(json['terjual_dasar']),
      terakhirTerjual: json['terakhir_terjual']?.toString(),
      itemDetails: rawDetails
          .whereType<Map>()
          .map((e) => ItemUnitDetail.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class InventoryItem {
  const InventoryItem({
    required this.idItem,
    required this.kodeItem,
    required this.namaItem,
    required this.kategori,
    required this.sisaStok,
    required this.minStok,
    required this.hargaBeli,
    required this.hargaJual,
    required this.keterangan,
    required this.itemDetails,
  });

  final String idItem;
  final String kodeItem;
  final String namaItem;
  final String kategori;
  final double sisaStok;
  final double? minStok;
  final double hargaBeli;
  final double hargaJual;
  final String keterangan;
  final List<ItemUnitDetail> itemDetails;

  List<UnitConversion> get units =>
      itemDetails.map((e) => e.toConversion()).toList();

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final rawDetails =
        (json['item_details'] ?? json['itemDetails']) as List? ?? const [];
    final rawMin = json['MinStok'];
    return InventoryItem(
      idItem: json['ID_Item']?.toString() ?? '',
      kodeItem: json['KodeItem']?.toString() ?? '',
      namaItem: json['NamaItem']?.toString() ?? '-',
      kategori: json['NamaKategori']?.toString().trim().isNotEmpty == true
          ? json['NamaKategori'].toString().trim()
          : 'Tanpa Kategori',
      sisaStok: asDouble(json['SisaStok']),
      minStok: rawMin == null ? null : asDouble(rawMin),
      hargaBeli: asDouble(json['HargaBeli']),
      hargaJual: asDouble(json['HargaJual']),
      keterangan: json['Keterangan']?.toString().trim() ?? '',
      itemDetails: rawDetails
          .whereType<Map>()
          .map((e) => ItemUnitDetail.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class ReceivablesSummary {
  const ReceivablesSummary({
    required this.totalPiutang,
    required this.totalPelanggan,
    required this.avgPiutang,
    required this.maxPiutang,
    this.topDebtor,
  });

  final double totalPiutang;
  final int totalPelanggan;
  final double avgPiutang;
  final double maxPiutang;
  final DebtorCustomer? topDebtor;

  factory ReceivablesSummary.fromJson(Map<String, dynamic> json) {
    final rawTop = json['top_debtor'];
    return ReceivablesSummary(
      totalPiutang: asDouble(json['total_piutang']),
      totalPelanggan: asInt(json['total_pelanggan']),
      avgPiutang: asDouble(json['avg_piutang']),
      maxPiutang: asDouble(json['max_piutang']),
      topDebtor: rawTop is Map
          ? DebtorCustomer.fromJson(Map<String, dynamic>.from(rawTop))
          : null,
    );
  }
}

class DebtorCustomer {
  const DebtorCustomer({
    required this.id,
    required this.nama,
    required this.alamat,
    required this.telepon,
    required this.levelHarga,
    required this.sisaPiutang,
  });

  final String id;
  final String nama;
  final String alamat;
  final String telepon;
  final int levelHarga;
  final double sisaPiutang;

  factory DebtorCustomer.fromJson(Map<String, dynamic> json) {
    return DebtorCustomer(
      id: json['ID_Customer']?.toString() ?? '',
      nama: json['NamaCustomer']?.toString().trim().isNotEmpty == true
          ? json['NamaCustomer'].toString().trim()
          : 'Pelanggan',
      alamat: json['Alamat']?.toString().trim() ?? '',
      telepon: json['Telepon']?.toString().trim() ?? '',
      levelHarga: asInt(json['LevelHarga'], fallback: 1),
      sisaPiutang: asDouble(json['SisaPiutang']),
    );
  }
}

class DebtRepaymentEntry {
  const DebtRepaymentEntry({
    required this.id,
    required this.nomorBukti,
    required this.metodeBayar,
    required this.noReferensi,
    required this.kasir,
    required this.customerName,
    required this.jumlahBayar,
    required this.sisaSebelumnya,
    required this.sisaSekarang,
    required this.keterangan,
    required this.createdAt,
  });

  final String id;
  final String nomorBukti;
  final String metodeBayar;
  final String noReferensi;
  final String kasir;
  final String customerName;
  final double jumlahBayar;
  final double sisaSebelumnya;
  final double sisaSekarang;
  final String keterangan;
  final String createdAt;

  factory DebtRepaymentEntry.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final customerName = customer is Map
        ? (customer['NamaCustomer']?.toString().trim() ?? '')
        : '';
    return DebtRepaymentEntry(
      id: json['id']?.toString() ?? '',
      nomorBukti: json['NomorBukti']?.toString().trim() ?? '-',
      metodeBayar: json['MetodeBayar']?.toString().trim().isNotEmpty == true
          ? json['MetodeBayar'].toString().trim()
          : 'Tunai',
      noReferensi: json['NoReferensi']?.toString().trim() ?? '',
      kasir: json['Usern']?.toString().trim().isNotEmpty == true
          ? json['Usern'].toString().trim()
          : '-',
      customerName: customerName,
      jumlahBayar: asDouble(json['JumlahBayar']),
      sisaSebelumnya: asDouble(json['SisaPiutangSebelumnya']),
      sisaSekarang: asDouble(json['SisaPiutangSekarang']),
      keterangan: json['Keterangan']?.toString().trim() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class UnpaidTransactionItem {
  const UnpaidTransactionItem({
    required this.id,
    required this.nomorFaktur,
    required this.tanggal,
    required this.totalPenjualan,
    required this.totalPiutang,
    required this.kasir,
  });

  final String id;
  final String nomorFaktur;
  final String tanggal;
  final double totalPenjualan;
  final double totalPiutang;
  final String kasir;

  factory UnpaidTransactionItem.fromJson(Map<String, dynamic> json) {
    return UnpaidTransactionItem(
      id: json['ID_Penjualan']?.toString() ?? '',
      nomorFaktur: json['NomorFaktur']?.toString() ?? '-',
      tanggal: json['Tanggal']?.toString() ?? '',
      totalPenjualan: asDouble(json['TotalPenjualan']),
      totalPiutang: asDouble(json['TotalPiutang']),
      kasir: json['Usern']?.toString().trim().isNotEmpty == true
          ? json['Usern'].toString().trim()
          : '-',
    );
  }
}

class CustomerDebtDetail {
  const CustomerDebtDetail({
    required this.unpaidTransactions,
    required this.saldoPelanggan,
    required this.saldoDiLuarNota,
    required this.repayments,
  });

  final List<UnpaidTransactionItem> unpaidTransactions;
  final double saldoPelanggan;
  final double saldoDiLuarNota;
  final List<DebtRepaymentEntry> repayments;
}
