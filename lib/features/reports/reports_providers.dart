import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_provider.dart';

enum ReportPeriod { today, thisWeek, thisMonth, allTime }

final reportPeriodProvider =
    StateProvider<ReportPeriod>((ref) => ReportPeriod.allTime);

DateTime? _getStartDate(ReportPeriod period) {
  final now = DateTime.now();
  switch (period) {
    case ReportPeriod.today:
      return DateTime(now.year, now.month, now.day);
    case ReportPeriod.thisWeek:
      return now.subtract(Duration(days: now.weekday - 1));
    case ReportPeriod.thisMonth:
      return DateTime(now.year, now.month, 1);
    case ReportPeriod.allTime:
      return null;
  }
}

class TopProduct {
  final String name;
  final int quantitySold;
  final double revenue;

  TopProduct(
      {required this.name, required this.quantitySold, required this.revenue});
}

class CashierStats {
  final String name;
  final int totalSales;
  final double totalRevenue;

  CashierStats(
      {required this.name,
      required this.totalSales,
      required this.totalRevenue});
}

// --- TOP PRODUCTS ---
final topSellingProductsProvider =
    FutureProvider.autoDispose<List<TopProduct>>((ref) async {
  final db = ref.watch(databaseProvider);
  final period = ref.watch(reportPeriodProvider);
  final start = _getStartDate(period);

  final query = db.customSelect(
    '''
    SELECT p.name, SUM(si.quantity) as total_qty, SUM(si.total_price) as total_rev
    FROM sale_items si
    JOIN products p ON p.id = si.product_id
    JOIN sales s ON s.id = si.sale_id
    ${start != null ? 'WHERE s.created_at >= ?' : ''}
    GROUP BY si.product_id
    ORDER BY total_qty DESC
    LIMIT 5
    ''',
    variables: start != null ? [Variable.withDateTime(start)] : [],
    readsFrom: {db.saleItems, db.products, db.sales},
  );

  final rows = await query.get();
  return rows.map((row) {
    return TopProduct(
      name: row.read<String>('name'),
      quantitySold: row.read<int?>('total_qty') ?? 0,
      revenue: row.read<double?>('total_rev') ?? 0.0,
    );
  }).toList();
});

// --- TOTAL REVENUE ---
final totalRevenueProvider = FutureProvider.autoDispose<double>((ref) async {
  final db = ref.watch(databaseProvider);
  final period = ref.watch(reportPeriodProvider);
  final start = _getStartDate(period);

  final query = db.customSelect(
    'SELECT COALESCE(SUM(total), 0) AS total FROM sales ${start != null ? 'WHERE created_at >= ?' : ''}',
    variables: start != null ? [Variable.withDateTime(start)] : [],
    readsFrom: {db.sales},
  );
  final result = await query.getSingle();
  return result.read<double>('total');
});

// --- TOTAL TAX COLLECTED ---
final totalTaxProvider = FutureProvider.autoDispose<double>((ref) async {
  final db = ref.watch(databaseProvider);
  final period = ref.watch(reportPeriodProvider);
  final start = _getStartDate(period);

  final query = db.customSelect(
    'SELECT COALESCE(SUM(tax), 0) AS total_tax FROM sales ${start != null ? 'WHERE created_at >= ?' : ''}',
    variables: start != null ? [Variable.withDateTime(start)] : [],
    readsFrom: {db.sales},
  );
  final result = await query.getSingle();
  return result.read<double>('total_tax');
});

// --- TOTAL EXPENSES ---
final totalExpensesProvider = FutureProvider.autoDispose<double>((ref) async {
  final db = ref.watch(databaseProvider);
  final period = ref.watch(reportPeriodProvider);
  final start = _getStartDate(period);

  final query = db.customSelect(
    'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses ${start != null ? 'WHERE date >= ?' : ''}',
    variables: start != null ? [Variable.withDateTime(start)] : [],
    readsFrom: {db.expenses},
  );
  final result = await query.getSingle();
  return result.read<double>('total');
});

// --- CASHIER PERFORMANCE ---
final cashierPerformanceProvider =
    FutureProvider.autoDispose<List<CashierStats>>((ref) async {
  final db = ref.watch(databaseProvider);
  final period = ref.watch(reportPeriodProvider);
  final start = _getStartDate(period);

  final query = db.customSelect(
    '''
    SELECT u.name, COUNT(s.id) as total_sales, SUM(s.total) as total_revenue
    FROM sales s
    JOIN users u ON u.id = s.user_id
    ${start != null ? 'WHERE s.created_at >= ?' : ''}
    GROUP BY s.user_id
    ORDER BY total_revenue DESC
    ''',
    variables: start != null ? [Variable.withDateTime(start)] : [],
    readsFrom: {db.sales, db.users},
  );

  final rows = await query.get();
  return rows.map((row) {
    return CashierStats(
      name: row.read<String>('name'),
      totalSales: row.read<int?>('total_sales') ?? 0,
      totalRevenue: row.read<double?>('total_revenue') ?? 0.0,
    );
  }).toList();
});
