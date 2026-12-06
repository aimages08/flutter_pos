import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/status_badge.dart';
import '../products/product_providers.dart';
import '../settings/settings_providers.dart';
import 'inventory_providers.dart';
import 'stock_adjustment_dialog.dart';

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final stats = ref.watch(inventoryStatsProvider);
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Inventory',
            subtitle: 'Stock levels, valuations and alerts.',
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Stats Row (FIXED FOR MOBILE) ──────────────────────────────
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 600;

              if (isMobile) {
                return Column(
                  children: [
                    _StatCard(
                      title: 'Total Items',
                      value: '${stats.totalItems}',
                      icon: Icons.inventory,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _StatCard(
                      title: 'Inventory Value',
                      value: '$currency${stats.totalValue.toStringAsFixed(2)}',
                      icon: Icons.attach_money,
                      color: AppColors.success,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _StatCard(
                      title: 'Low Stock Alerts',
                      value: '${stats.lowStockCount}',
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.danger,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: 'Total Items',
                      value: '${stats.totalItems}',
                      icon: Icons.inventory,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _StatCard(
                      title: 'Inventory Value',
                      value: '$currency${stats.totalValue.toStringAsFixed(2)}',
                      icon: Icons.attach_money,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _StatCard(
                      title: 'Low Stock Alerts',
                      value: '${stats.lowStockCount}',
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Product List ───────────────────────────────────────────
          Text('Stock Levels', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),

          productsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allProducts) {
              if (allProducts.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No products found.'),
                    ),
                  ),
                );
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allProducts.length / _itemsPerPage).ceil();

              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex = (startIndex + _itemsPerPage > allProducts.length)
                  ? allProducts.length
                  : startIndex + _itemsPerPage;

              final paginatedProducts =
                  allProducts.sublist(startIndex, endIndex);

              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    // Table Header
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
                              child: Text('Product',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Status',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 1,
                              child: Text('Stock',
                                  textAlign: TextAlign.right,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),
                    // Table Body (Paginated)
                    for (final p in paginatedProducts)
                      InkWell(
                        onTap: () => _openAdjustmentDialog(context, ref, p),
                        child: Container(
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name,
                                        style: AppTypography.titleMedium),
                                    Text('SKU: ${p.sku ?? "—"}',
                                        style: AppTypography.bodySmall),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: StatusBadge(
                                    label: p.stockQuantity <= p.minStockAlert
                                        ? 'Low Stock'
                                        : 'In Stock',
                                    tone: p.stockQuantity <= p.minStockAlert
                                        ? StatusTone.danger
                                        : StatusTone.success,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  '${p.stockQuantity}',
                                  textAlign: TextAlign.right,
                                  style: AppTypography.numberSmall.copyWith(
                                    color: p.stockQuantity <= p.minStockAlert
                                        ? AppColors.danger
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // --- PAGINATION CONTROLS ---
                    if (totalPages > 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Showing ${startIndex + 1}-$endIndex of ${allProducts.length} items',
                              style: AppTypography.bodySmall,
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.chevron_left),
                                  tooltip: 'Previous Page',
                                  onPressed: _currentPage > 0
                                      ? () => setState(() => _currentPage--)
                                      : null,
                                ),
                                Text(
                                  'Page ${_currentPage + 1} of $totalPages',
                                  style: AppTypography.bodyMedium,
                                ),
                                IconButton(
                                  icon: const Icon(Icons.chevron_right),
                                  tooltip: 'Next Page',
                                  onPressed: _currentPage < totalPages - 1
                                      ? () => setState(() => _currentPage++)
                                      : null,
                                ),
                              ],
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

  Future<void> _openAdjustmentDialog(
      BuildContext context, WidgetRef ref, dynamic product) async {
    final didAdjust = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StockAdjustmentDialog(product: product),
    );

    if (didAdjust == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock adjusted successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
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
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: AppTypography.numberMedium),
        ],
      ),
    );
  }
}
