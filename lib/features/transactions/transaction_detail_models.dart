import 'package:mobile_pos/core/utils/formatters.dart';

class TransactionDetailItem {
  const TransactionDetailItem({
    required this.kodeItem,
    required this.namaItem,
    required this.jumlah,
    required this.satuan,
    required this.hargaBeliSatuan,
    required this.totalHargaBeli,
    required this.hargaJualSatuan,
    required this.totalHargaJual,
    required this.profitItem,
    required this.hasStoredProfit,
  });

  final String kodeItem;
  final String namaItem;
  final double jumlah;
  final String satuan;
  final double hargaBeliSatuan;
  final double totalHargaBeli;
  final double hargaJualSatuan;
  final double totalHargaJual;
  final double profitItem;
  final bool hasStoredProfit;

  double get subtotal =>
      totalHargaJual != 0 ? totalHargaJual : hargaJualSatuan * jumlah;

  double get costTotal =>
      totalHargaBeli != 0 ? totalHargaBeli : hargaBeliSatuan * jumlah;

  /// Mengikuti `itemProfitInfo` di `TransactionDetailModal.jsx`: pakai `ProfitItem` jika ada.
  double get profit => hasStoredProfit ? profitItem : (subtotal - costTotal);

  double get marginPct => subtotal > 0 ? (profit / subtotal) * 100 : 0;

  factory TransactionDetailItem.fromJson(Map<String, dynamic> json) {
    final rawProfit = json['ProfitItem'];
    return TransactionDetailItem(
      kodeItem: json['KodeItem']?.toString() ?? '',
      namaItem: json['NamaItem']?.toString() ?? '-',
      jumlah: asDouble(json['Jumlah']),
      satuan: json['Satuan']?.toString() ?? '',
      hargaBeliSatuan: asDouble(json['HargaBeliSatuan']),
      totalHargaBeli: asDouble(json['TotalHargaBeli']),
      hargaJualSatuan: asDouble(
        json['HargaSatuan'] ?? json['HargaJualSatuan'],
      ),
      totalHargaJual: asDouble(
        json['Subtotal'] ?? json['TotalHargaJual'],
      ),
      profitItem: asDouble(rawProfit),
      hasStoredProfit: rawProfit != null && rawProfit.toString().trim().isNotEmpty,
    );
  }
}

class TransactionDetailHeader {
  const TransactionDetailHeader({
    required this.id,
    required this.nomorFaktur,
    required this.tanggal,
    required this.namaCustomer,
    required this.kasir,
    required this.totalPenjualan,
    required this.totalBayar,
    required this.totalPiutang,
    required this.isCash,
    required this.metodeBayar,
    required this.noReferensi,
  });

  final String id;
  final String nomorFaktur;
  final String tanggal;
  final String namaCustomer;
  final String kasir;
  final double totalPenjualan;
  final double totalBayar;
  final double totalPiutang;
  final bool isCash;
  final String metodeBayar;
  final String noReferensi;

  String get tipeLabel => isCash ? 'Tunai' : 'Piutang';
  bool get isLunas => !isCash && totalPiutang <= 0;

  factory TransactionDetailHeader.fromJson(Map<String, dynamic> json) {
    final rawCash = json['Cash']?.toString().trim();
    return TransactionDetailHeader(
      id: json['ID_Penjualan']?.toString() ?? '',
      nomorFaktur: json['NomorFaktur']?.toString() ?? '-',
      tanggal:
          (json['Tanggal'] ?? json['UpdateTerakhir'])?.toString() ?? '',
      namaCustomer: (json['NamaCustomer']?.toString().trim().isNotEmpty ?? false)
          ? json['NamaCustomer'].toString().trim()
          : 'UMUM',
      kasir: (json['Usern']?.toString().trim().isNotEmpty ?? false)
          ? json['Usern'].toString().trim()
          : '-',
      totalPenjualan: asDouble(json['TotalPenjualan']),
      totalBayar: asDouble(json['TotalBayar']),
      totalPiutang: asDouble(json['TotalPiutang']),
      isCash: rawCash == '1',
      metodeBayar: (json['MetodeBayar']?.toString().trim().isNotEmpty ?? false)
          ? json['MetodeBayar'].toString().trim()
          : 'Tunai',
      noReferensi: json['NoReferensi']?.toString().trim() ?? '',
    );
  }
}

class TransactionDetail {
  const TransactionDetail({
    required this.header,
    required this.items,
  });

  final TransactionDetailHeader header;
  final List<TransactionDetailItem> items;

  double get totalCost =>
      items.fold(0, (sum, item) => sum + item.costTotal);

  double get totalProfit =>
      items.fold(0, (sum, item) => sum + item.profit);

  double get totalMarginPct =>
      header.totalPenjualan > 0 ? (totalProfit / header.totalPenjualan) * 100 : 0;

  factory TransactionDetail.fromJson(Map<String, dynamic> json) {
    final rawHeader = json['header'];
    final rawItems = (json['items'] as List?) ?? const [];
    return TransactionDetail(
      header: TransactionDetailHeader.fromJson(
        rawHeader is Map
            ? Map<String, dynamic>.from(rawHeader)
            : const <String, dynamic>{},
      ),
      items: rawItems
          .whereType<Map>()
          .map((e) => TransactionDetailItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
