import 'package:mobile_pos/core/utils/formatters.dart';
import 'package:mobile_pos/features/analytics/analytics_models.dart';
import 'package:mobile_pos/features/auth/auth_models.dart';

class RecentTransaction {
  const RecentTransaction({
    required this.id,
    required this.noBukti,
    required this.namaPelanggan,
    required this.nominal,
    required this.kasir,
    required this.waktu,
    required this.tipe,
    required this.lunas,
    this.metode = 'Tunai',
  });

  final String id;
  final String noBukti;
  final String namaPelanggan;
  final double nominal;
  final String kasir;
  final String waktu;
  final String tipe;
  final bool lunas;
  final String metode;

  bool get isTunai => tipe.toLowerCase() == 'tunai';

  factory RecentTransaction.fromJson(Map<String, dynamic> json) {
    final rawMetode = json['metode']?.toString().trim();
    return RecentTransaction(
      id: json['id']?.toString() ?? '',
      noBukti: json['no_bukti']?.toString() ?? '-',
      namaPelanggan: (json['nama_pelanggan']?.toString().trim().isNotEmpty ?? false)
          ? json['nama_pelanggan'].toString().trim()
          : 'UMUM',
      nominal: asDouble(json['nominal']),
      kasir: (json['kasir']?.toString().trim().isNotEmpty ?? false)
          ? json['kasir'].toString().trim()
          : 'sistem',
      waktu: json['waktu']?.toString() ?? '',
      tipe: json['tipe']?.toString() ?? 'Tunai',
      lunas: json['lunas'] == true,
      metode: (rawMetode != null && rawMetode.isNotEmpty) ? rawMetode : 'Tunai',
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.totalPenjualanHariIni,
    required this.penyesuaianReturHariIni,
    required this.totalTransaksiHariIni,
    required this.totalPelanggan,
    required this.totalPiutangTertunda,
    required this.jumlahFakturTertunda,
    required this.recentTransactions,
    this.perMetodeBayarHariIni = const [],
  });

  final double totalPenjualanHariIni;
  final double penyesuaianReturHariIni;
  final int totalTransaksiHariIni;
  final int totalPelanggan;
  final double totalPiutangTertunda;
  final int jumlahFakturTertunda;
  final List<RecentTransaction> recentTransactions;
  final List<PaymentMethodStat> perMetodeBayarHariIni;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rawRecent = (json['recent_transactions'] as List?) ?? const [];
    final rawMethods = (json['per_metode_bayar_hari_ini'] as List?) ?? const [];
    return DashboardSummary(
      totalPenjualanHariIni: asDouble(json['total_penjualan_hari_ini']),
      penyesuaianReturHariIni: asDouble(json['penyesuaian_retur_hari_ini']),
      totalTransaksiHariIni: asInt(json['total_transaksi_hari_ini']),
      totalPelanggan: asInt(json['total_pelanggan']),
      totalPiutangTertunda: asDouble(json['total_piutang_tertunda']),
      jumlahFakturTertunda: asInt(json['jumlah_faktur_tertunda']),
      recentTransactions: rawRecent
          .whereType<Map>()
          .map((e) => RecentTransaction.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      perMetodeBayarHariIni: rawMethods
          .whereType<Map>()
          .map((e) => PaymentMethodStat.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class TodayFinanceAudit {
  const TodayFinanceAudit({
    required this.grossRevenue,
    required this.grossProfit,
    required this.grossMargin,
    required this.cashSales,
    required this.creditSales,
    required this.debtRepaymentsReceived,
  });

  final double grossRevenue;
  final double grossProfit;
  final double grossMargin;
  final double cashSales;
  final double creditSales;
  final double debtRepaymentsReceived;

  factory TodayFinanceAudit.fromJson(Map<String, dynamic> json) {
    final finance = json['finance'] is Map
        ? Map<String, dynamic>.from(json['finance'] as Map)
        : json;
    return TodayFinanceAudit(
      grossRevenue: asDouble(finance['gross_revenue']),
      grossProfit: asDouble(finance['gross_profit']),
      grossMargin: asDouble(finance['gross_margin']),
      cashSales: asDouble(finance['cash_sales']),
      creditSales: asDouble(finance['credit_sales']),
      debtRepaymentsReceived: asDouble(finance['debt_repayments_received']),
    );
  }
}

class StockAlertSummary {
  const StockAlertSummary({
    required this.habis,
    required this.menipis,
    required this.total,
    required this.windowDays,
  });

  final int habis;
  final int menipis;
  final int total;
  final int windowDays;

  factory StockAlertSummary.fromJson(Map<String, dynamic> json) {
    return StockAlertSummary(
      habis: asInt(json['habis']),
      menipis: asInt(json['menipis']),
      total: asInt(json['total']),
      windowDays: asInt(json['window_days'], fallback: 30),
    );
  }
}

class DashboardData {
  const DashboardData({
    required this.summary,
    this.syncStatus,
    this.todayFinance,
    this.stockAlerts,
  });

  final DashboardSummary summary;
  final SyncStatus? syncStatus;
  final TodayFinanceAudit? todayFinance;
  final StockAlertSummary? stockAlerts;
}
