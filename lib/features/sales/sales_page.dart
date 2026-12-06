import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/status_badge.dart';
import '../pos/print_service.dart';
import '../settings/settings_providers.dart';
import 'sales_providers.dart';

class SalesPage extends ConsumerStatefulWidget {
  const SalesPage({super.key});

  @override
  ConsumerState<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends ConsumerState<SalesPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final salesAsync = ref.watch(salesHistoryProvider);
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Sales History',
            subtitle: 'View completed sales, invoices and receipts.',
          ),
          const SizedBox(height: AppSpacing.lg),
          salesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allSales) {
              if (allSales.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                          'No sales recorded yet. Go to POS to make a sale!'),
                    ),
                  ),
                );
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allSales.length / _itemsPerPage).ceil();
              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex = (startIndex + _itemsPerPage > allSales.length)
                  ? allSales.length
                  : startIndex + _itemsPerPage;

              final paginatedSales = allSales.sublist(startIndex, endIndex);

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
                              flex: 2,
                              child: Text('Invoice #',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Date',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Method',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Total',
                                  textAlign: TextAlign.right,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),

                    // Table Body (Paginated)
                    for (final sale in paginatedSales)
                      InkWell(
                        onTap: () => _showReceipt(context, sale),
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
                                flex: 2,
                                child: Text(sale.invoiceNumber,
                                    style: AppTypography.titleMedium),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '${sale.createdAt.year}-${sale.createdAt.month.toString().padLeft(2, '0')}-${sale.createdAt.day.toString().padLeft(2, '0')} ${sale.createdAt.hour.toString().padLeft(2, '0')}:${sale.createdAt.minute.toString().padLeft(2, '0')}',
                                  style: AppTypography.bodyMedium,
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: StatusBadge(
                                    label: sale.paymentMethod,
                                    tone: sale.paymentMethod == 'Cash'
                                        ? StatusTone.success
                                        : StatusTone.info,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '$currency${sale.total.toStringAsFixed(2)}',
                                  textAlign: TextAlign.right,
                                  style: AppTypography.numberSmall,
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
                              'Showing ${startIndex + 1}-$endIndex of ${allSales.length} sales',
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

  void _showReceipt(BuildContext context, dynamic sale) {
    showDialog(
      context: context,
      builder: (ctx) => _ReceiptDialog(sale: sale),
    );
  }
}

/// A self-contained receipt dialog that fetches its own items.
class _ReceiptDialog extends ConsumerWidget {
  final dynamic sale;
  const _ReceiptDialog({required this.sale});

  String _getProductName(List<dynamic> products, int id) {
    for (var p in products) {
      if (p.id == id) return p.name;
    }
    return 'Unknown Item';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(saleItemsProvider(sale.id));
    final productsAsync = ref.watch(receiptProductsProvider(sale.id));
    final currency = ref.watch(currencyProvider);

    return Dialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                  child: Text('Receipt', style: AppTypography.headlineMedium)),
              const SizedBox(height: AppSpacing.xs),
              Center(
                  child:
                      Text(sale.invoiceNumber, style: AppTypography.bodySmall)),
              const Divider(height: AppSpacing.xl),

              // Items List
              itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (items) {
                  return productsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('Error: $e'),
                    data: (products) {
                      return Column(
                        children: [
                          for (final item in items)
                            Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.quantity}x ${_getProductName(products, item.productId)}',
                                      style: AppTypography.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                      '$currency${item.totalPrice.toStringAsFixed(2)}',
                                      style: AppTypography.bodyMedium),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),

              const Divider(height: AppSpacing.xl),

              // Totals
              _row('Subtotal', sale.subtotal, currency),
              if (sale.discount > 0) _row('Discount', -sale.discount, currency),
              if (sale.tax > 0) _row('Tax', sale.tax, currency),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total', style: AppTypography.titleMedium),
                  Text('$currency${sale.total.toStringAsFixed(2)}',
                      style: AppTypography.numberMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Reprint Button
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.print),
                      label: const Text('Reprint'),
                      onPressed: () async {
                        try {
                          // Fetch items + products so the receipt is not blank
                          final items =
                              await ref.read(saleItemsProvider(sale.id).future);
                          final products = await ref
                              .read(receiptProductsProvider(sale.id).future);

                          final printItems = items.map((it) {
                            final prod = products.firstWhere(
                              (p) => p.id == it.productId,
                              orElse: () => throw Exception(
                                  'Product ${it.productId} not found'),
                            );
                            return {
                              'name': prod.name,
                              'qty': it.quantity,
                              'price': it.unitPrice.toStringAsFixed(2),
                              'total': it.totalPrice.toStringAsFixed(2),
                            };
                          }).toList();

                          final printService = PrintService();
                          final printers = await printService.getPrinters();
                          if (printers.isNotEmpty) {
                            await printService.connect(printers.first);
                            await printService.printReceipt(
                              storeName: ref.read(storeNameProvider),
                              invoiceNumber: sale.invoiceNumber,
                              items: printItems,
                              total: sale.total,
                              discount: sale.discount,
                              tax: sale.tax,
                              paymentMethod: sale.paymentMethod,
                              currency: currency,
                              printer: printers.first,
                            );
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('No printer found.')),
                              );
                            }
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Print failed: $e')),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, double value, String currency) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodySmall),
          Text('$currency${value.toStringAsFixed(2)}',
              style: AppTypography.bodyMedium),
        ],
      ),
    );
  }
}
