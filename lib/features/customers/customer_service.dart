import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final customerServiceProvider = Provider<CustomerService>((ref) {
  return CustomerService(ref.watch(databaseProvider));
});

class CustomerService {
  final AppDatabase db;
  CustomerService(this.db);

  Future<int> addCustomer({
    required String name,
    String? phone,
    String? email,
    double openingBalance = 0.0,
  }) async {
    return db.into(db.customers).insert(
          CustomersCompanion.insert(
            name: name,
            phone: Value(phone),
            email: Value(email),
            openingBalance: Value(openingBalance),
          ),
        );
  }

  Future<bool> updateCustomer({
    required int id,
    required String name,
    String? phone,
    String? email,
    double openingBalance = 0.0,
  }) async {
    final rowsAffected =
        await (db.update(db.customers)..where((c) => c.id.equals(id))).write(
      CustomersCompanion(
        name: Value(name),
        phone: Value(phone),
        email: Value(email),
        openingBalance: Value(openingBalance),
      ),
    );
    return rowsAffected > 0;
  }

  // --- UPDATED: SAFE DELETE WITH SAFEGUARDS ---
  Future<void> deleteCustomer(int id) async {
    // 1. Check for sales history
    final sales = await (db.select(db.sales)
          ..where((s) => s.customerId.equals(id)))
        .get();
    if (sales.isNotEmpty) {
      throw Exception(
          'Cannot delete: ${sales.length} sales reference this customer. Mark as inactive instead.');
    }

    // 2. Check for payment history
    final payments = await (db.select(db.customerPayments)
          ..where((p) => p.customerId.equals(id)))
        .get();
    if (payments.isNotEmpty) {
      throw Exception(
          'Cannot delete: ${payments.length} payment records exist for this customer.');
    }

    // 3. Check for outstanding balance
    final customer = await (db.select(db.customers)
          ..where((c) => c.id.equals(id)))
        .getSingle();
    if (customer.outstandingBalance > 0) {
      throw Exception(
          'Cannot delete: Customer owes ${customer.outstandingBalance.toStringAsFixed(2)}. Collect payment first.');
    }

    // 4. Safe to delete (no history)
    await (db.delete(db.customers)..where((c) => c.id.equals(id))).go();
  }

  // --- Receive Payment from Customer ---
  Future<void> receivePayment({
    required int customerId,
    required double amount,
  }) async {
    await db.transaction(() async {
      final customer = await (db.select(db.customers)
            ..where((c) => c.id.equals(customerId)))
          .getSingle();

      final newBalance = customer.outstandingBalance - amount;
      await (db.update(db.customers)..where((c) => c.id.equals(customerId)))
          .write(
        CustomersCompanion(
          outstandingBalance: Value(newBalance < 0 ? 0 : newBalance),
        ),
      );

      await db.into(db.customerPayments).insert(
            CustomerPaymentsCompanion.insert(
              customerId: customerId,
              amount: amount,
              notes: const Value('Payment received'),
            ),
          );

      final activeSession = await (db.select(db.cashRegisterSessions)
            ..where((s) => s.closedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

      if (activeSession != null) {
        await (db.update(db.cashRegisterSessions)
              ..where((s) => s.id.equals(activeSession.id)))
            .write(
          CashRegisterSessionsCompanion(
            expectedCash: Value(activeSession.expectedCash + amount),
          ),
        );
      }
    });
  }
}
