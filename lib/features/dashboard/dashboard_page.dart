import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';

double _d(num? v) => (v ?? 0).toDouble();
int _i(num? v) => (v ?? 0).toInt();

final dashboardStatsProvider = FutureProvider.autoDispose((ref) async {
  final db = ref.watch(databaseProvider);

  final salesTotal = await db.customSelect(
    'SELECT COALESCE(SUM(total), 0) AS total FROM sales',
    readsFrom: {db.sales},
  ).getSingle();

  final cogsTotal = await db.customSelect(
    '''
    SELECT COALESCE(SUM(si.quantity * p.purchase_price), 0) AS cogs 
    FROM sale_items si 
    JOIN products p ON p.id = si.product_id
    ''',
    readsFrom: {db.saleItems, db.products},
  ).getSingle();

  final expensesTotal = await db.customSelect(
    'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses',
    readsFrom: {db.expenses},
  ).getSingle();

  final unknownCost = await db.customSelect(
    '''
    SELECT COUNT(*) AS c
    FROM sale_items si
    JOIN products p ON p.id = si.product_id
    WHERE p.purchase_price = 0
    ''',
    readsFrom: {db.saleItems, db.products},
  ).getSingle();

  final productCount = await db.customSelect(
    'SELECT COUNT(*) AS c FROM products',
    readsFrom: {db.products},
  ).getSingle();

  final orderCount = await db.customSelect(
    'SELECT COUNT(*) AS c FROM sales',
    readsFrom: {db.sales},
  ).getSingle();

  final customerCount = await db.customSelect(
    'SELECT COUNT(*) AS c FROM customers',
    readsFrom: {db.customers},
  ).getSingle();

  final lowStock = await db.customSelect(
    'SELECT id, name, stock_quantity FROM products '
    'WHERE stock_quantity <= min_stock_alert ORDER BY stock_quantity ASC LIMIT 5',
    readsFrom: {db.products},
  ).get();

  final recentSales = await db.customSelect(
    'SELECT invoice_number, total, created_at FROM sales '
    'ORDER BY created_at DESC LIMIT 5',
    readsFrom: {db.sales},
  ).get();

  final revenue = _d(salesTotal.data['total'] as num?);
  final cogs = _d(cogsTotal.data['cogs'] as num?);
  final expenses = _d(expensesTotal.data['total'] as num?);

  final grossProfit = revenue - cogs;
  final netProfit = grossProfit - expenses;
  final margin = revenue > 0 ? (netProfit / revenue * 100) : 0.0;

  return {
    'sales': revenue,
    'cogs': cogs,
    'expenses': expenses,
    'grossProfit': grossProfit,
    'profit': netProfit,
    'margin': margin,
    'unknownCostCount': _i(unknownCost.data['c'] as num?),
    'products': _i(productCount.data['c'] as num?),
    'orders': _i(orderCount.data['c'] as num?),
    'customers': _i(customerCount.data['c'] as num?),
    'lowStock': lowStock
        .map((r) => {
              'id': _i(r.data['id'] as num?),
              'name': (r.data['name'] ?? '') as String,
              'qty': _i(r.data['stock_quantity'] as num?),
            })
        .toList(),
    'recentSales': recentSales
        .map((r) => {
              'invoice': (r.data['invoice_number'] ?? '') as String,
              'total': _d(r.data['total'] as num?),
              'createdAt': r.data['created_at']?.toString() ?? '',
            })
        .toList(),
  };
});

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Dashboard',
            subtitle: 'Overview of your store performance today.',
          ),
          const SizedBox(height: AppSpacing.lg),
          stats.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatsRow(data: data),
                const SizedBox(height: AppSpacing.lg),
                _FinancialBreakdown(data: data),
                if (_i(data['unknownCostCount'] as num?) > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  _UnknownCostWarning(
                      count: _i(data['unknownCostCount'] as num?)),
                ],
                const SizedBox(height: AppSpacing.lg),

                // --- FIXED: Responsive layout for low stock and recent sales ---
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 800;
                    if (isMobile) {
                      return Column(
                        children: [
                          _LowStockCard(items: data['lowStock'] as List),
                          const SizedBox(height: AppSpacing.md),
                          _RecentSalesCard(items: data['recentSales'] as List),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _LowStockCard(items: data['lowStock'] as List),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _RecentSalesCard(
                              items: data['recentSales'] as List),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top 4 KPI cards ────────────────────────────────────────────────────────
class _StatsRow extends ConsumerWidget {
  final Map<String, dynamic> data;
  const _StatsRow({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);
    final revenue = _d(data['sales'] as num?);
    final grossProfit = _d(data['grossProfit'] as num?);
    final netProfit = _d(data['profit'] as num?);
    final margin = _d(data['margin'] as num?);

    final stats = [
      _Stat('Revenue', '$currency${revenue.toStringAsFixed(2)}',
          Icons.attach_money, AppColors.success),
      _Stat(
          'Gross Profit',
          '$currency${grossProfit.toStringAsFixed(2)}',
          Icons.trending_up,
          grossProfit >= 0 ? AppColors.primary : AppColors.danger),
      _Stat(
          'Net Profit',
          '$currency${netProfit.toStringAsFixed(2)}',
          Icons.account_balance_wallet,
          netProfit >= 0 ? AppColors.primary : AppColors.danger),
      _Stat('Profit Margin', '${margin.toStringAsFixed(1)}%', Icons.percent,
          margin >= 0 ? AppColors.info : AppColors.danger),
    ];

    return LayoutBuilder(builder: (context, c) {
      // 1 column on small phones, 2 on large phones, 4 on desktop
      final perRow = c.maxWidth > 900 ? 4 : (c.maxWidth > 450 ? 2 : 1);
      final spacing = AppSpacing.md * (perRow - 1);
      final w = (c.maxWidth - spacing) / perRow;
      return Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: stats
            .map((s) => SizedBox(width: w, child: _StatCard(s: s)))
            .toList(),
      );
    });
  }
}

class _Stat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  _Stat(this.label, this.value, this.icon, this.color);
}

class _StatCard extends StatelessWidget {
  final _Stat s;
  const _StatCard({required this.s});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: s.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(s.icon, color: s.color, size: 20),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(s.value, style: AppTypography.numberMedium),
          const SizedBox(height: 4),
          Text(s.label, style: AppTypography.bodySmall),
        ],
      ),
    );
  }
}

// ── Profit breakdown card ──────────────────────────────────────────────────
class _FinancialBreakdown extends ConsumerWidget {
  final Map<String, dynamic> data;
  const _FinancialBreakdown({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);
    final revenue = _d(data['sales'] as num?);
    final cogs = _d(data['cogs'] as num?);
    final expenses = _d(data['expenses'] as num?);
    final grossProfit = _d(data['grossProfit'] as num?);
    final netProfit = _d(data['profit'] as num?);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text('Profit Breakdown',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          ),
          const Divider(height: 1),
          _row('Revenue (net of discounts)',
              '$currency${revenue.toStringAsFixed(2)}', AppColors.success),
          _row('− Cost of Goods Sold', '-$currency${cogs.toStringAsFixed(2)}',
              AppColors.danger),
          _row('= Gross Profit', '$currency${grossProfit.toStringAsFixed(2)}',
              grossProfit >= 0 ? AppColors.primary : AppColors.danger,
              bold: true),
          _row('− Operating Expenses',
              '-$currency${expenses.toStringAsFixed(2)}', AppColors.danger),
          _row('= Net Profit', '$currency${netProfit.toStringAsFixed(2)}',
              netProfit >= 0 ? AppColors.success : AppColors.danger,
              bold: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, Color color, {bool bold = false}) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // FIXED: Wrapped in Expanded to prevent text overflow on mobile
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w600 : FontWeight.normal)),
          ),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.normal)),
        ],
      ),
    );
  }
}

// ── Warning banner for products with no purchase price ─────────────────────
class _UnknownCostWarning extends StatelessWidget {
  final int count;
  const _UnknownCostWarning({required this.count});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: AppColors.warning, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              '$count sold item(s) are linked to products with no purchase '
              'price set. Profit may be overstated. Fix them in '
              'Inventory → Products.',
              style: AppTypography.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Existing helper cards ──────────────────────────────────────────────────
class _LowStockCard extends StatelessWidget {
  final List items;
  const _LowStockCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text('Low Stock Alerts',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          ),
          const Divider(height: 1),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Text('All products are well stocked!',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            )
          else
            ...items.take(5).map((i) => ListTile(
                  dense: true,
                  title: Text(i['name'] as String),
                  trailing: Text('${i['qty']} left',
                      style: const TextStyle(color: AppColors.danger)),
                )),
        ],
      ),
    );
  }
}

class _RecentSalesCard extends ConsumerWidget {
  final List items;
  const _RecentSalesCard({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text('Recent Transactions',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          ),
          const Divider(height: 1),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Text('No sales recorded yet.',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            )
          else
            ...items.take(5).map((r) => ListTile(
                  dense: true,
                  title: Text(r['invoice'] as String),
                  trailing: Text(
                      '$currency${_d(r['total'] as num?).toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w600)),
                )),
        ],
      ),
    );
  }
}
