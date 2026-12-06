import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../settings/settings_providers.dart';

final customerLedgerProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, customerId) async {
  final db = ref.watch(databaseProvider);
  final sales = await (db.select(db.sales)
        ..where((s) => s.customerId.equals(customerId))
        ..orderBy([(s) => OrderingTerm.desc(s.createdAt)]))
      .get();
  final payments = await (db.select(db.customerPayments)
        ..where((p) => p.customerId.equals(customerId))
        ..orderBy([(p) => OrderingTerm.desc(p.paymentDate)]))
      .get();
  return {'sales': sales, 'payments': payments};
});

class CustomerLedgerDialog extends ConsumerWidget {
  final Customer customer;
  const CustomerLedgerDialog({super.key, required this.customer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledgerAsync = ref.watch(customerLedgerProvider(customer.id));
    final currency = ref.watch(currencyProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 600),
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${customer.name}\'s Ledger', style: AppTypography.headlineMedium),
                          Text('Balance: $currency${customer.outstandingBalance.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.danger)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Purchases (Sales)'),
                  Tab(text: 'Payments (Received)'),
                ],
              ),
              Expanded(
                child: ledgerAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (data) {
                    final sales = data['sales'] as List<Sale>;
                    final payments = data['payments'] as List<CustomerPayment>;

                    return TabBarView(
                      children: [
                        // Sales Tab
                        sales.isEmpty
                            ? const Center(child: Text('No purchases yet.'))
                            : ListView.builder(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                itemCount: sales.length,
                                itemBuilder: (context, i) {
                                  final s = sales[i];
                                  return ListTile(
                                    title: Text(s.invoiceNumber),
                                    subtitle: Text(s.paymentMethod),
                                    trailing: Text('$currency${s.total.toStringAsFixed(2)}'),
                                  );
                                },
                              ),
                        // Payments Tab
                        payments.isEmpty
                            ? const Center(child: Text('No payments yet.'))
                            : ListView.builder(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                itemCount: payments.length,
                                itemBuilder: (context, i) {
                                  final p = payments[i];
                                  return ListTile(
                                    title: const Text('Payment Received'),
                                    subtitle: Text('${p.paymentDate.year}-${p.paymentDate.month}-${p.paymentDate.day}'),
                                    trailing: Text('$currency${p.amount.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.success)),
                                  );
                                },
                              ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}