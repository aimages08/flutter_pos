import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import '../../core/database/database_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'return_service.dart';

// Fetch the Return History from the new table
final returnHistoryProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.returnsLog)
        ..orderBy([(r) => OrderingTerm.desc(r.createdAt)]))
      .watch();
});

class ReturnsPage extends ConsumerStatefulWidget {
  const ReturnsPage({super.key});

  @override
  ConsumerState<ReturnsPage> createState() => _ReturnsPageState();
}

class _ReturnsPageState extends ConsumerState<ReturnsPage> {
  final _invoiceCtrl = TextEditingController();
  bool _searching = false;
  String? _error;
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  Sale? _foundSale;
  List<SaleItem> _saleItems = [];
  Map<int, bool> _selectedItems = {};
  Map<int, int> _returnQuantities = {};

  Future<void> _searchInvoice() async {
    final invoice = _invoiceCtrl.text.trim();
    if (invoice.isEmpty) return;

    setState(() {
      _searching = true;
      _error = null;
      _foundSale = null;
      _saleItems = [];
      _selectedItems = {};
      _returnQuantities = {};
    });

    final db = ref.read(databaseProvider);

    try {
      final sales = await (db.select(db.sales)
            ..where((s) => s.invoiceNumber.equals(invoice)))
          .get();

      if (sales.isEmpty) {
        setState(() {
          _error = 'Invoice not found.';
          _searching = false;
        });
        return;
      }

      final sale = sales.first;
      final items = await (db.select(db.saleItems)
            ..where((s) => s.saleId.equals(sale.id)))
          .get();

      setState(() {
        _foundSale = sale;
        _saleItems = items;
        for (var item in items) {
          _selectedItems[item.id] = true;
          _returnQuantities[item.id] = item.quantity;
        }
        _searching = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Database error: $e';
        _searching = false;
      });
    }
  }

  Future<void> _processReturn() async {
    if (_foundSale == null) return;

    final itemsToReturn = _saleItems
        .where((i) => _selectedItems[i.id] == true)
        .map((i) => SaleItem(
              id: i.id,
              saleId: i.saleId,
              productId: i.productId,
              quantity: _returnQuantities[i.id] ?? i.quantity,
              unitPrice: i.unitPrice,
              totalPrice: i.totalPrice,
              purchasePriceSnapshot: i.purchasePriceSnapshot,
            ))
        .toList();

    if (itemsToReturn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No items selected for return.')),
      );
      return;
    }

    try {
      await ref.read(returnServiceProvider).processReturn(
            sale: _foundSale!,
            itemsToReturn: itemsToReturn,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Return processed successfully!'),
            backgroundColor: AppColors.success),
      );

      // Reset UI
      setState(() {
        _invoiceCtrl.clear();
        _foundSale = null;
        _saleItems = [];
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Failed to process return: $e'),
            backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  void dispose() {
    _invoiceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Returns',
            subtitle: 'Handle product returns, refunds and restocking.',
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── PROCESS RETURN BOX ──
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: AppInput(
                    label: 'Invoice Number',
                    hint: 'e.g. INV-20231026-0001',
                    controller: _invoiceCtrl,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                AppButton(
                  label: _searching ? 'Searching...' : 'Find Invoice',
                  icon: Icons.search,
                  isLoading: _searching,
                  onPressed: _searching ? null : _searchInvoice,
                ),
              ],
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],

          // ── SEARCH RESULTS ──
          if (_foundSale != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Items in Invoice ${_foundSale!.invoiceNumber}',
                style: AppTypography.titleLarge),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var item in _saleItems) _buildReturnItem(item, currency),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton(
                  label: 'Process Return & Refund',
                  icon: Icons.assignment_return,
                  variant: AppButtonVariant.primary,
                  onPressed: _processReturn,
                ),
              ],
            ),
          ],

          // ── RETURN HISTORY TABLE ──
          const SizedBox(height: AppSpacing.xl),
          Text('Return History', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          Consumer(
            builder: (context, ref, child) {
              final historyAsync = ref.watch(returnHistoryProvider);
              return historyAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (history) {
                  if (history.isEmpty) {
                    return const AppCard(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: Text('No returns recorded yet.'),
                        ),
                      ),
                    );
                  }

                  // --- PAGINATION LOGIC ---
                  final totalPages = (history.length / _itemsPerPage).ceil();
                  if (_currentPage >= totalPages) {
                    _currentPage = totalPages - 1;
                  }

                  final startIndex = _currentPage * _itemsPerPage;
                  final endIndex = (startIndex + _itemsPerPage > history.length)
                      ? history.length
                      : startIndex + _itemsPerPage;

                  final paginatedHistory =
                      history.sublist(startIndex, endIndex);

                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        // Header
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
                                  child: Text('Date',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              Expanded(
                                  flex: 2,
                                  child: Text('Invoice #',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              Expanded(
                                  flex: 2,
                                  child: Text('Refund Amount',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                            ],
                          ),
                        ),
                        // Body (Paginated)
                        for (var log in paginatedHistory)
                          FutureBuilder<Sale?>(
                            future: (ref
                                    .read(databaseProvider)
                                    .select(ref.read(databaseProvider).sales)
                                  ..where((s) => s.id.equals(log.saleId)))
                                .getSingleOrNull(),
                            builder: (context, snapshot) {
                              final invoiceNumber =
                                  snapshot.hasData && snapshot.data != null
                                      ? snapshot.data!.invoiceNumber
                                      : 'Unknown';

                              return Container(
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
                                      child: Text(
                                        '${log.createdAt.year}-${log.createdAt.month.toString().padLeft(2, '0')}-${log.createdAt.day.toString().padLeft(2, '0')} ${log.createdAt.hour.toString().padLeft(2, '0')}:${log.createdAt.minute.toString().padLeft(2, '0')}',
                                        style: AppTypography.bodyMedium,
                                      ),
                                    ),
                                    Expanded(
                                        flex: 2,
                                        child: Text(invoiceNumber,
                                            style: AppTypography.titleMedium)),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '$currency${log.totalRefund.toStringAsFixed(2)}',
                                        textAlign: TextAlign.right,
                                        style: AppTypography.numberSmall
                                            .copyWith(color: AppColors.danger),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                        // Pagination Controls (Fixed const issue)
                        if (totalPages > 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Showing ${startIndex + 1}-$endIndex of ${history.length} returns',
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
                                        style: AppTypography.bodyMedium),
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
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReturnItem(SaleItem item, String currency) {
    final isSelected = _selectedItems[item.id] ?? false;

    return FutureBuilder<List<Product>>(
      future: (ref
              .read(databaseProvider)
              .select(ref.read(databaseProvider).products)
            ..where((p) => p.id.equals(item.productId)))
          .get(),
      builder: (context, snapshot) {
        final productName = snapshot.hasData && snapshot.data!.isNotEmpty
            ? snapshot.data!.first.name
            : 'Loading...';

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            border:
                Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
          ),
          child: Row(
            children: [
              Checkbox(
                value: isSelected,
                onChanged: (val) {
                  setState(() {
                    _selectedItems[item.id] = val ?? false;
                  });
                },
              ),
              Expanded(
                flex: 3,
                child: Text(productName, style: AppTypography.titleMedium),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Qty: ${item.quantity}',
                  style: AppTypography.bodyMedium,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '$currency${item.totalPrice.toStringAsFixed(2)}',
                  textAlign: TextAlign.right,
                  style: AppTypography.numberSmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
