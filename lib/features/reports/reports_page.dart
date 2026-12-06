import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'reports_providers.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final revenueAsync = ref.watch(totalRevenueProvider);
    final totalExpenses = ref.watch(totalExpensesProvider);
    final totalTax = ref.watch(totalTaxProvider);
    final topProductsAsync = ref.watch(topSellingProductsProvider);
    final cashierAsync = ref.watch(cashierPerformanceProvider);
    final period = ref.watch(reportPeriodProvider);

    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Reports',
            subtitle:
                'Financial overview, cashier performance, and top products.',
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── DATE FILTER ───────────────────────────────────────
          SegmentedButton<ReportPeriod>(
            segments: const [
              ButtonSegment(value: ReportPeriod.today, label: Text('Today')),
              ButtonSegment(
                  value: ReportPeriod.thisWeek, label: Text('This Week')),
              ButtonSegment(
                  value: ReportPeriod.thisMonth, label: Text('This Month')),
              ButtonSegment(
                  value: ReportPeriod.allTime, label: Text('All Time')),
            ],
            selected: {period},
            onSelectionChanged: (set) {
              ref.read(reportPeriodProvider.notifier).state = set.first;
            },
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── FINANCIAL OVERVIEW ───────────────────────────────────────
          revenueAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (revenue) {
              final expenses =
                  totalExpenses.maybeWhen(data: (v) => v, orElse: () => 0.0);
              final tax = totalTax.maybeWhen(data: (v) => v, orElse: () => 0.0);
              final profit = revenue - expenses;

              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  _StatCard(
                    title: 'Total Revenue',
                    value: '$currency${revenue.toStringAsFixed(2)}',
                    icon: Icons.trending_up,
                    color: AppColors.success,
                  ),
                  _StatCard(
                    title: 'Tax Collected',
                    value: '$currency${tax.toStringAsFixed(2)}',
                    icon: Icons.account_balance,
                    color: AppColors.info,
                  ),
                  _StatCard(
                    title: 'Total Expenses',
                    value: '$currency${expenses.toStringAsFixed(2)}',
                    icon: Icons.trending_down,
                    color: AppColors.danger,
                  ),
                  _StatCard(
                    title: 'Net Profit',
                    value: '$currency${profit.toStringAsFixed(2)}',
                    icon: Icons.account_balance_wallet,
                    color: profit >= 0 ? AppColors.primary : AppColors.danger,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: AppSpacing.xl),

          // ── CASHIER PERFORMANCE ─────────────────────────────────────
          Text('Cashier Performance', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          cashierAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (cashiers) {
              if (cashiers.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No sales data for this period.'),
                    ),
                  ),
                );
              }
              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        border: const Border(
                            bottom: BorderSide(color: AppColors.border)),
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                              flex: 3,
                              child: Text('Employee',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Total Sales',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Revenue',
                                  textAlign: TextAlign.right,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),
                    for (final c in cashiers)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: AppColors.border, width: 0.5)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                flex: 3,
                                child: Text(c.name,
                                    style: AppTypography.titleMedium)),
                            Expanded(
                                flex: 2,
                                child: Text('${c.totalSales} invoices',
                                    style: AppTypography.bodyMedium)),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$currency${c.totalRevenue.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: AppTypography.numberSmall
                                    .copyWith(color: AppColors.success),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: AppSpacing.xl),

          // ── TOP SELLING PRODUCTS ─────────────────────────────────────
          Text('Top Selling Products', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          topProductsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (products) {
              if (products.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No sales data for this period.'),
                    ),
                  ),
                );
              }
              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        border: const Border(
                            bottom: BorderSide(color: AppColors.border)),
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                              flex: 1,
                              child: Text('#',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 4,
                              child: Text('Product Name',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Qty Sold',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Revenue',
                                  textAlign: TextAlign.right,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),
                    for (var i = 0; i < products.length; i++)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: AppColors.border, width: 0.5)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                flex: 1,
                                child: Text('${i + 1}',
                                    style: AppTypography.titleMedium)),
                            Expanded(
                                flex: 4,
                                child: Text(products[i].name,
                                    style: AppTypography.titleMedium)),
                            Expanded(
                                flex: 2,
                                child: Text('${products[i].quantitySold}',
                                    style: AppTypography.bodyMedium)),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$currency${products[i].revenue.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: AppTypography.numberSmall
                                    .copyWith(color: AppColors.success),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: Text(title, style: AppTypography.labelMedium)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(value,
                style: AppTypography.numberMedium.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
