import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'customer_dialog.dart';
import 'customer_ledger_dialog.dart';
import 'customer_payment_dialog.dart';
import 'customer_providers.dart';
import 'customer_service.dart';

class CustomersPage extends ConsumerStatefulWidget {
  const CustomersPage({super.key});

  @override
  ConsumerState<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends ConsumerState<CustomersPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersProvider);
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Customers',
            subtitle: 'Profiles, purchase history and outstanding balances.',
            trailing: AppButton(
              label: 'New Customer',
              icon: Icons.add,
              onPressed: () => _openCustomerDialog(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          customersAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allCustomers) {
              if (allCustomers.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child:
                          Text('No customers yet. Add your first one above.'),
                    ),
                  ),
                );
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allCustomers.length / _itemsPerPage).ceil();
              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex =
                  (startIndex + _itemsPerPage > allCustomers.length)
                      ? allCustomers.length
                      : startIndex + _itemsPerPage;

              final paginatedCustomers =
                  allCustomers.sublist(startIndex, endIndex);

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
                              child: Text('Name',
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
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold))),
                          SizedBox(width: 180), // Space for actions
                        ],
                      ),
                    ),

                    // Table Body (Paginated)
                    for (final c in paginatedCustomers)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: AppColors.border, width: 0.5)),
                        ),
                        child: Row(
                          children: [
                            // Name & Email
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.name,
                                      style: AppTypography.titleMedium),
                                  if (c.email != null && c.email!.isNotEmpty)
                                    Text(c.email!,
                                        style: AppTypography.bodySmall),
                                ],
                              ),
                            ),

                            // Phone
                            Expanded(
                              flex: 2,
                              child: Text(
                                c.phone ?? '—',
                                style: AppTypography.bodyMedium,
                              ),
                            ),

                            // Total Balance
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$currency${(c.openingBalance + c.outstandingBalance).toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: AppTypography.numberSmall.copyWith(
                                  color: (c.openingBalance +
                                              c.outstandingBalance) >
                                          0
                                      ? AppColors.danger
                                      : AppColors.success,
                                ),
                              ),
                            ),

                            // Actions
                            SizedBox(
                              width: 180,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.history, size: 20),
                                    tooltip: 'View Khata / History',
                                    onPressed: () => showDialog(
                                      context: context,
                                      builder: (_) =>
                                          CustomerLedgerDialog(customer: c),
                                    ),
                                  ),
                                  if ((c.outstandingBalance +
                                          c.openingBalance) >
                                      0)
                                    IconButton(
                                      icon: const Icon(Icons.payments_outlined,
                                          size: 20, color: AppColors.success),
                                      tooltip: 'Receive Payment',
                                      onPressed: () =>
                                          _openPaymentDialog(context, ref, c),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    tooltip: 'Edit',
                                    onPressed: () => _openCustomerDialog(
                                        context, ref,
                                        customer: c),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20, color: AppColors.danger),
                                    tooltip: 'Delete',
                                    onPressed: () =>
                                        _confirmDelete(context, ref, c),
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
                              'Showing ${startIndex + 1}-$endIndex of ${allCustomers.length} customers',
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

  Future<void> _openCustomerDialog(BuildContext context, WidgetRef ref,
      {dynamic customer}) async {
    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CustomerDialog(customer: customer),
    );

    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(customer == null ? 'Customer added!' : 'Customer updated!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _openPaymentDialog(
      BuildContext context, WidgetRef ref, dynamic customer) async {
    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CustomerPaymentDialog(customer: customer),
    );

    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment received!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, dynamic customer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Customer?'),
        content: Text('Are you sure you want to delete "${customer.name}"?'),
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
      await ref.read(customerServiceProvider).deleteCustomer(customer.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Customer deleted.')),
        );
      }
    }
  }
}
