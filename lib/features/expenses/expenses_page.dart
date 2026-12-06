import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'expense_dialog.dart';
import 'expense_service.dart';

class ExpensesPage extends ConsumerStatefulWidget {
  const ExpensesPage({super.key});

  @override
  ConsumerState<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends ConsumerState<ExpensesPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(expensesProvider);
    final totalExpenses = ref.watch(totalExpensesProvider);
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Expenses',
            subtitle: 'Record and track business expenses.',
            trailing: AppButton(
              label: 'Log Expense',
              icon: Icons.add,
              onPressed: () => _openExpenseDialog(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Total Expenses Card
          AppCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.receipt_long, color: AppColors.danger),
                ),
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Expenses', style: AppTypography.labelMedium),
                    Text('$currency${totalExpenses.toStringAsFixed(2)}',
                        style: AppTypography.numberLarge),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Expenses List
          expensesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allExpenses) {
              if (allExpenses.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No expenses logged yet.'),
                    ),
                  ),
                );
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allExpenses.length / _itemsPerPage).ceil();
              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex = (startIndex + _itemsPerPage > allExpenses.length)
                  ? allExpenses.length
                  : startIndex + _itemsPerPage;

              final paginatedExpenses =
                  allExpenses.sublist(startIndex, endIndex);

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
                              flex: 3,
                              child: Text('Title',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Category',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Date',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 2,
                              child: Text('Amount',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold))),
                          SizedBox(width: 48), // Space for delete
                        ],
                      ),
                    ),

                    // Body (Paginated)
                    for (final e in paginatedExpenses)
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
                              child: Text(e.title,
                                  style: AppTypography.titleMedium),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(e.category,
                                  style: AppTypography.bodyMedium),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}',
                                style: AppTypography.bodySmall,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$currency${e.amount.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: AppTypography.numberSmall
                                    .copyWith(color: AppColors.danger),
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              child: IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    size: 20, color: AppColors.danger),
                                onPressed: () =>
                                    _deleteExpense(context, ref, e.id),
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
                              'Showing ${startIndex + 1}-$endIndex of ${allExpenses.length} expenses',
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

  Future<void> _openExpenseDialog(BuildContext context, WidgetRef ref) async {
    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ExpenseDialog(),
    );

    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Expense logged!'),
            backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _deleteExpense(
      BuildContext context, WidgetRef ref, int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: const Text('Are you sure you want to remove this expense?'),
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
      await ref.read(expenseServiceProvider).deleteExpense(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense deleted.')),
        );
      }
    }
  }
}
