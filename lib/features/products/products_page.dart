import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_button.dart';
import 'product_providers.dart';
import 'product_service.dart'; // Has csvServiceProvider
import 'add_product_dialog.dart';
import 'edit_product_dialog.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 20; // 20 items per page

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- FIXED: Changed Row to Wrap for responsive mobile layout ---
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                Text('Products', style: AppTypography.headlineMedium),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppButton(
                      label: 'Import',
                      icon: Icons.upload_file,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _importCsv(context, ref),
                    ),
                    AppButton(
                      label: 'Export',
                      icon: Icons.download,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _exportCsv(context, ref),
                    ),
                    AppButton(
                      label: 'Add',
                      icon: Icons.add,
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => const ProductDialog(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (allProducts) {
                  if (allProducts.isEmpty) {
                    return const Center(child: Text('No products yet.'));
                  }

                  // --- PAGINATION LOGIC ---
                  final totalPages =
                      (allProducts.length / _itemsPerPage).ceil();

                  // Safety check: if current page no longer exists after deletion
                  if (_currentPage >= totalPages) {
                    _currentPage = totalPages - 1;
                  }

                  final startIndex = _currentPage * _itemsPerPage;
                  final endIndex =
                      (startIndex + _itemsPerPage > allProducts.length)
                          ? allProducts.length
                          : startIndex + _itemsPerPage;

                  final paginatedProducts =
                      allProducts.sublist(startIndex, endIndex);

                  return Column(
                    children: [
                      // List of Products
                      Expanded(
                        child: ListView.separated(
                          itemCount: paginatedProducts.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final p = paginatedProducts[i];
                            return ListTile(
                              title: Text(p.name),
                              subtitle: Text(
                                'Stock: ${p.stockQuantity}  •  '
                                'Price: \$${p.sellingPrice.toStringAsFixed(2)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    tooltip: 'Edit',
                                    onPressed: () => showDialog(
                                      context: context,
                                      builder: (_) =>
                                          EditProductDialog(product: p),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20, color: AppColors.danger),
                                    tooltip: 'Delete',
                                    onPressed: () =>
                                        _confirmDelete(context, ref, p),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),

                      // --- PAGINATION CONTROLS ---
                      if (totalPages > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: const BoxDecoration(
                            border: Border(
                                top: BorderSide(color: AppColors.border)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Showing ${startIndex + 1}-$endIndex of ${allProducts.length} products',
                                style: AppTypography.bodySmall,
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left),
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
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importCsv(BuildContext context, WidgetRef ref) async {
    try {
      final count = await ref.read(csvServiceProvider).importProductsFromCsv();
      if (count > 0 && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Successfully imported $count products!'),
              backgroundColor: AppColors.success),
        );
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No products imported.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Import failed: $e'),
              backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    try {
      final path = await ref.read(csvServiceProvider).exportProductsToCsv();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Exported to: $path'),
              backgroundColor: AppColors.success,
              duration: const Duration(seconds: 5)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Export failed: $e'),
              backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, dynamic product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text(
            'Are you sure you want to delete "${product.name}"? It will be hidden from the POS, but past sales history will be kept.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(productServiceProvider).deleteProduct(product.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Product deleted.'),
                backgroundColor: AppColors.success),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Error: $e'), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }
}
