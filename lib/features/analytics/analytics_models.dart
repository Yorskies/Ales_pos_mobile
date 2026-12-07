import 'package:mobile_pos/core/utils/formatters.dart';

class PaymentMethodStat {
  const PaymentMethodStat({
    required this.metode,
    required this.jumlah,
    required this.transaksi,
    this.penjualan = 0,
    this.pelunasan = 0,
    this.jumlahPelunasan = 0,
  });

  final String metode;
  final double penjualan;
  final double pelunasan;
  final double jumlah;
  final int transaksi;
  final int jumlahPelunasan;

  factory PaymentMethodStat.fromJson(Map<String, dynamic> json) {
    final jumlah = asDouble(json['jumlah']);
    final pelunasan = asDouble(json['pelunasan']);
    final penjualan = json.containsKey('penjualan')
        ? asDouble(json['penjualan'])
        : (jumlah - pelunasan);
    return PaymentMethodStat(
      metode: json['metode']?.toString() ?? '-',
      penjualan: penjualan,
      pelunasan: pelunasan,
      jumlah: jumlah,
      transaksi: asInt(json['transaksi']),
      jumlahPelunasan: asInt(json['jumlah_pelunasan']),
    );
  }
}

class BusinessAuditData {
  const BusinessAuditData({
    required this.grossRevenue,
    required this.grossProfit,
    required this.cogs,
    required this.grossMargin,
    required this.totalTransactions,
    required this.avgTransactionValue,
    required this.cashSales,
    required this.creditSales,
    required this.debtRepaymentsReceived,
    required this.returnRevenueAdjustment,
    required this.byPaymentMethod,
    required this.totalItemTypes,
    required this.totalPhysicalStock,
  });

  final double grossRevenue;
  final double grossProfit;
  final double cogs;
  final double grossMargin;
  final int totalTransactions;
  final double avgTransactionValue;
  final double cashSales;
  final double creditSales;
  final double debtRepaymentsReceived;
  final double returnRevenueAdjustment;
  final List<PaymentMethodStat> byPaymentMethod;
  final int totalItemTypes;
  final double totalPhysicalStock;

  factory BusinessAuditData.fromJson(Map<String, dynamic> json) {
    final finance = json['finance'] is Map
        ? Map<String, dynamic>.from(json['finance'] as Map)
        : const <String, dynamic>{};
    final inventory = json['inventory'] is Map
        ? Map<String, dynamic>.from(json['inventory'] as Map)
        : const <String, dynamic>{};
    final rawMethods = (finance['by_payment_method'] as List?) ?? const [];

    return BusinessAuditData(
      grossRevenue: asDouble(finance['gross_revenue']),
      grossProfit: asDouble(finance['gross_profit']),
      cogs: asDouble(finance['cogs']),
      grossMargin: asDouble(finance['gross_margin']),
      totalTransactions: asInt(finance['total_transactions']),
      avgTransactionValue: asDouble(finance['avg_transaction_value']),
      cashSales: asDouble(finance['cash_sales']),
      creditSales: asDouble(finance['credit_sales']),
      debtRepaymentsReceived: asDouble(finance['debt_repayments_received']),
      returnRevenueAdjustment: asDouble(finance['return_revenue_adjustment']),
      byPaymentMethod: rawMethods
          .whereType<Map>()
          .map((e) => PaymentMethodStat.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      totalItemTypes: asInt(inventory['total_item_types']),
      totalPhysicalStock: asDouble(inventory['total_physical_stock']),
    );
  }
}

class SalesTrendPoint {
  const SalesTrendPoint({
    required this.label,
    required this.revenue,
    required this.profit,
    required this.transactions,
  });

  final String label;
  final double revenue;
  final double profit;
  final int transactions;

  factory SalesTrendPoint.fromJson(Map<String, dynamic> json) {
    return SalesTrendPoint(
      label: (json['hour_label'] ?? json['date'])?.toString() ?? '-',
      revenue: asDouble(json['revenue']),
      profit: asDouble(json['profit']),
      transactions: asInt(json['transactions']),
    );
  }
}

class FinancialAnalyticsData {
  const FinancialAnalyticsData({
    required this.audit,
    required this.trend,
  });

  final BusinessAuditData audit;
  final List<SalesTrendPoint> trend;
}

class ProductRankItem {
  const ProductRankItem({
    required this.idItem,
    required this.kodeItem,
    required this.namaItem,
    required this.categoryName,
    required this.totalQty,
    required this.totalRevenue,
    required this.totalProfit,
    required this.units,
  });

  final String idItem;
  final String kodeItem;
  final String namaItem;
  final String categoryName;
  final double totalQty;
  final double totalRevenue;
  final double totalProfit;
  final List<UnitConversion> units;

  factory ProductRankItem.fromJson(Map<String, dynamic> json) {
    final rawUnits = (json['units'] as List?) ?? const [];
    return ProductRankItem(
      idItem: json['ID_Item']?.toString() ?? '',
      kodeItem: json['KodeItem']?.toString() ?? '',
      namaItem: json['NamaItem']?.toString() ?? '-',
      categoryName: json['category_name']?.toString() ?? 'Tanpa Kategori',
      totalQty: asDouble(json['total_qty']),
      totalRevenue: asDouble(json['total_revenue']),
      totalProfit: asDouble(json['total_profit']),
      units: rawUnits
          .whereType<Map>()
          .map((e) => UnitConversion.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CategoryShare {
  const CategoryShare({
    required this.categoryName,
    required this.totalRevenue,
    required this.totalProfit,
    required this.totalProducts,
    required this.revenueSharePct,
  });

  final String categoryName;
  final double totalRevenue;
  final double totalProfit;
  final int totalProducts;
  final double revenueSharePct;

  factory CategoryShare.fromJson(Map<String, dynamic> json) {
    return CategoryShare(
      categoryName: json['category_name']?.toString() ?? 'Tanpa Kategori',
      totalRevenue: asDouble(json['total_revenue']),
      totalProfit: asDouble(json['total_profit']),
      totalProducts: asInt(json['total_products']),
      revenueSharePct: asDouble(json['revenue_share_pct']),
    );
  }
}

class ProductAnalyticsData {
  const ProductAnalyticsData({
    required this.topByQty,
    required this.topByRevenue,
    required this.topByProfit,
    required this.worstByQty,
    required this.categories,
  });

  final List<ProductRankItem> topByQty;
  final List<ProductRankItem> topByRevenue;
  final List<ProductRankItem> topByProfit;
  final List<ProductRankItem> worstByQty;
  final List<CategoryShare> categories;

  static List<ProductRankItem> _parseProducts(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => ProductRankItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  factory ProductAnalyticsData.fromJson(Map<String, dynamic> json) {
    final rawCats = (json['categories'] as List?) ?? const [];
    return ProductAnalyticsData(
      topByQty: _parseProducts(json['top_by_qty']),
      topByRevenue: _parseProducts(json['top_by_revenue']),
      topByProfit: _parseProducts(json['top_by_profit']),
      worstByQty: _parseProducts(json['worst_by_qty']),
      categories: rawCats
          .whereType<Map>()
          .map((e) => CategoryShare.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CashierStat {
  const CashierStat({
    required this.cashierName,
    required this.totalTransactions,
    required this.totalRevenue,
    required this.totalProfit,
    required this.avgBasketSize,
    required this.cashTransactions,
    required this.creditTransactions,
    required this.revenueSharePct,
  });

  final String cashierName;
  final int totalTransactions;
  final double totalRevenue;
  final double totalProfit;
  final double avgBasketSize;
  final int cashTransactions;
  final int creditTransactions;
  final double revenueSharePct;

  factory CashierStat.fromJson(Map<String, dynamic> json) {
    return CashierStat(
      cashierName: json['cashier_name']?.toString() ?? 'Kasir',
      totalTransactions: asInt(json['total_transactions']),
      totalRevenue: asDouble(json['total_revenue']),
      totalProfit: asDouble(json['total_profit']),
      avgBasketSize: asDouble(json['avg_basket_size']),
      cashTransactions: asInt(json['cash_transactions']),
      creditTransactions: asInt(json['credit_transactions']),
      revenueSharePct: asDouble(json['revenue_share_pct']),
    );
  }
}

class HourlyBucket {
  const HourlyBucket({
    required this.hour,
    required this.hourLabel,
    required this.transactions,
    required this.revenue,
  });

  final int hour;
  final String hourLabel;
  final int transactions;
  final double revenue;

  factory HourlyBucket.fromJson(Map<String, dynamic> json) {
    return HourlyBucket(
      hour: asInt(json['hour']),
      hourLabel: json['hour_label']?.toString() ?? '00:00',
      transactions: asInt(json['transactions']),
      revenue: asDouble(json['revenue']),
    );
  }
}

class DailyBucket {
  const DailyBucket({
    required this.dayName,
    required this.transactions,
    required this.revenue,
  });

  final String dayName;
  final int transactions;
  final double revenue;

  factory DailyBucket.fromJson(Map<String, dynamic> json) {
    return DailyBucket(
      dayName: json['day_name']?.toString() ?? '-',
      transactions: asInt(json['transactions']),
      revenue: asDouble(json['revenue']),
    );
  }
}

class CashierAndPeakData {
  const CashierAndPeakData({
    required this.cashiers,
    required this.topCashier,
    required this.hourly,
    required this.daily,
    required this.busiestHourLabel,
    required this.busiestHourTx,
    required this.busiestDayLabel,
    required this.busiestDayTx,
  });

  final List<CashierStat> cashiers;
  final String topCashier;
  final List<HourlyBucket> hourly;
  final List<DailyBucket> daily;
  final String busiestHourLabel;
  final int busiestHourTx;
  final String busiestDayLabel;
  final int busiestDayTx;

  factory CashierAndPeakData.fromResponses({
    required Map<String, dynamic> cashierData,
    required Map<String, dynamic> peakData,
  }) {
    final rawCashiers = (cashierData['cashiers'] as List?) ?? const [];
    final summary = cashierData['summary'] is Map
        ? Map<String, dynamic>.from(cashierData['summary'] as Map)
        : const <String, dynamic>{};

    final rawHourly = (peakData['hourly'] as List?) ?? const [];
    final rawDaily = (peakData['daily'] as List?) ?? const [];
    final busiestHour = peakData['busiest_hour'] is Map
        ? Map<String, dynamic>.from(peakData['busiest_hour'] as Map)
        : const <String, dynamic>{};
    final busiestDay = peakData['busiest_day'] is Map
        ? Map<String, dynamic>.from(peakData['busiest_day'] as Map)
        : const <String, dynamic>{};

    return CashierAndPeakData(
      cashiers: rawCashiers
          .whereType<Map>()
          .map((e) => CashierStat.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      topCashier: summary['top_cashier']?.toString() ?? '-',
      hourly: rawHourly
          .whereType<Map>()
          .map((e) => HourlyBucket.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      daily: rawDaily
          .whereType<Map>()
          .map((e) => DailyBucket.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      busiestHourLabel: busiestHour['hour']?.toString() ?? '-',
      busiestHourTx: asInt(busiestHour['transactions']),
      busiestDayLabel: busiestDay['day_name']?.toString() ?? '-',
      busiestDayTx: asInt(busiestDay['transactions']),
    );
  }
}

class CustomerRankItem {
  const CustomerRankItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.transactionCount,
    required this.totalSpent,
    required this.avgSpent,
    required this.currentDebt,
  });

  final String id;
  final String name;
  final String phone;
  final int transactionCount;
  final double totalSpent;
  final double avgSpent;
  final double currentDebt;

  factory CustomerRankItem.fromJson(Map<String, dynamic> json) {
    return CustomerRankItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Pelanggan',
      phone: json['phone']?.toString().trim() ?? '',
      transactionCount: asInt(json['transaction_count']),
      totalSpent: asDouble(json['total_spent']),
      avgSpent: asDouble(json['avg_spent']),
      currentDebt: asDouble(json['current_debt']),
    );
  }
}

class CustomerAnalyticsData {
  const CustomerAnalyticsData({
    required this.totalActiveCustomers,
    required this.repeatCustomers,
    required this.repeatRatePct,
    required this.totalMemberRevenue,
    required this.umumTransactions,
    required this.umumRevenue,
    required this.topSpenders,
    required this.topRepeatBuyers,
  });

  final int totalActiveCustomers;
  final int repeatCustomers;
  final double repeatRatePct;
  final double totalMemberRevenue;
  final int umumTransactions;
  final double umumRevenue;
  final List<CustomerRankItem> topSpenders;
  final List<CustomerRankItem> topRepeatBuyers;

  factory CustomerAnalyticsData.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    List<CustomerRankItem> parseList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => CustomerRankItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return CustomerAnalyticsData(
      totalActiveCustomers: asInt(summary['total_active_customers']),
      repeatCustomers: asInt(summary['repeat_customers']),
      repeatRatePct: asDouble(summary['repeat_rate_pct']),
      totalMemberRevenue: asDouble(summary['total_member_revenue']),
      umumTransactions: asInt(summary['umum_transactions']),
      umumRevenue: asDouble(summary['umum_revenue']),
      topSpenders: parseList(json['top_spenders']),
      topRepeatBuyers: parseList(json['top_repeat_buyers']),
    );
  }
}
