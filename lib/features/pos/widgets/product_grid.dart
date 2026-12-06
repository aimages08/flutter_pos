import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../products/product_providers.dart';
import '../../settings/settings_providers.dart';
import '../pos_controller.dart';

class ProductGrid extends ConsumerStatefulWidget {
  const ProductGrid({super.key});

  @override
  ConsumerState<ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends ConsumerState<ProductGrid> {
  int _currentPage = 0;
  static const int _itemsPerPage = 24;

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final currency = ref.watch(currencyProvider);
    final searchQuery = ref.watch(posSearchQueryProvider).toLowerCase();

    ref.listen<String>(posSearchQueryProvider, (previous, next) {
      if (_currentPage != 0) {
        setState(() => _currentPage = 0);
      }
    });

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (products) {
        final filteredProducts = products.where((product) {
          if (searchQuery.isEmpty) return true;
          final matchesName = product.name.toLowerCase().contains(searchQuery);
          final matchesBarcode =
              product.barcode?.toLowerCase().contains(searchQuery) ?? false;
          return matchesName || matchesBarcode;
        }).toList();

        if (filteredProducts.isEmpty) {
          return const Center(child: Text('No products match your search.'));
        }

        final totalPages = (filteredProducts.length / _itemsPerPage).ceil();
        if (_currentPage >= totalPages) {
          _currentPage = totalPages - 1;
        }

        final startIndex = _currentPage * _itemsPerPage;
        final endIndex = (startIndex + _itemsPerPage > filteredProducts.length)
            ? filteredProducts.length
            : startIndex + _itemsPerPage;

        final paginatedProducts =
            filteredProducts.sublist(startIndex, endIndex);

        return Column(
          children: [
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisExtent: 120,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: paginatedProducts.length,
                itemBuilder: (context, index) {
                  final product = paginatedProducts[index];
                  final isOutOfStock = product.stockQuantity <= 0;

                  return InkWell(
                    onTap: () {
                      if (isOutOfStock) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${product.name} is out of stock!'),
                            backgroundColor: AppColors.danger,
                            duration: const Duration(seconds: 1),
                          ),
                        );
                        return;
                      }
                      ref
                          .read(posControllerProvider.notifier)
                          .addProduct(product);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Card(
                      elevation: 0,
                      color: isOutOfStock
                          ? Theme.of(context)
                              .scaffoldBackgroundColor
                              .withValues(alpha: 0.5)
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Theme.of(context).dividerTheme.color ??
                              AppColors.border,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isOutOfStock
                                    ? AppColors.textSecondary
                                    : null,
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '$currency${product.sellingPrice.toStringAsFixed(2)}',
                                  style: AppTypography.titleMedium.copyWith(
                                    color: isOutOfStock
                                        ? AppColors.textSecondary
                                        : AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  isOutOfStock
                                      ? 'Out of stock'
                                      : '${product.stockQuantity} in stock',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isOutOfStock
                                        ? AppColors.danger
                                        : AppColors.textSecondary,
                                    fontWeight:
                                        isOutOfStock ? FontWeight.bold : null,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (totalPages > 1)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).dividerTheme.color ??
                          AppColors.border,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'Previous Page',
                      onPressed: _currentPage > 0
                          ? () => setState(() => _currentPage--)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('Page ${_currentPage + 1} of $totalPages',
                          style: AppTypography.bodyMedium),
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
              ),
          ],
        );
      },
    );
  }
}
