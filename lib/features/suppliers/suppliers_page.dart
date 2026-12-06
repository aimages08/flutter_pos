import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'supplier_dialog.dart';
import 'supplier_payment_dialog.dart';
import 'supplier_service.dart';

class SuppliersPage extends ConsumerStatefulWidget {
  const SuppliersPage({super.key});

  @override
  ConsumerState<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends ConsumerState<SuppliersPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(suppliersProvider);
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Suppliers',
            subtitle: 'Supplier profiles, ledgers and purchase history.',
            trailing: AppButton(
              label: 'New Supplier',
              icon: Icons.add,
              onPressed: () => _openSupplierDialog(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          suppliersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allSuppliers) {
              if (allSuppliers.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No suppliers yet.'),
                    ),
                  ),
                );
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allSuppliers.length / _itemsPerPage).ceil();
              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex =
                  (startIndex + _itemsPerPage > allSuppliers.length)
                      ? allSuppliers.length
                      : startIndex + _itemsPerPage;

              final paginatedSuppliers =
                  allSuppliers.sublist(startIndex, endIndex);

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
                              child: Text('Supplier',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Contact',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Balance',
                                  textAlign: TextAlign.right,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          SizedBox(width: 140),
                        ],
                      ),
                    ),
                    // Table Body (Paginated)
                    for (final s in paginatedSuppliers)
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
                              child: Text(s.name,
                                  style: AppTypography.titleMedium),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(s.phone ?? '—',
                                  style: AppTypography.bodyMedium),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$currency${s.outstandingBalance.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: AppTypography.numberSmall.copyWith(
                                  color: s.outstandingBalance > 0
                                      ? AppColors.danger
                                      : AppColors.success,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 140,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (s.outstandingBalance > 0)
                                    IconButton(
                                      icon: const Icon(Icons.payments_outlined,
                                          size: 20, color: AppColors.success),
                                      tooltip: 'Pay Supplier',
                                      onPressed: () =>
                                          _openPaymentDialog(context, ref, s),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 20),
                                    onPressed: () => _openSupplierDialog(
                                        context, ref,
                                        supplier: s),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20, color: AppColors.danger),
                                    onPressed: () =>
                                        _deleteSupplier(context, ref, s),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                              'Showing ${startIndex + 1}-$endIndex of ${allSuppliers.length} suppliers',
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

  Future<void> _openSupplierDialog(
    BuildContext context,
    WidgetRef ref, {
    Supplier? supplier,
  }) async {
    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SupplierDialog(supplier: supplier),
    );
    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                supplier == null ? 'Supplier added!' : 'Supplier updated!'),
            backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _openPaymentDialog(
      BuildContext context, WidgetRef ref, Supplier supplier) async {
    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SupplierPaymentDialog(supplier: supplier),
    );
    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Payment made successfully!'),
            backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _deleteSupplier(
      BuildContext context, WidgetRef ref, Supplier supplier) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Supplier?'),
        content: const Text('Are you sure you want to remove this supplier?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(supplierServiceProvider).deleteSupplier(supplier.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Supplier deleted.'),
                backgroundColor: AppColors.success),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(e.toString()),
                backgroundColor: AppColors.danger,
                duration: const Duration(seconds: 5)),
          );
        }
      }
    }
  }
}
