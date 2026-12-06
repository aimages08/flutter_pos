import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

export '../../core/database/app_database.dart';

final supplierServiceProvider = Provider<SupplierService>((ref) {
  return SupplierService(ref.watch(databaseProvider));
});

/// Stream-less one-shot list of suppliers, watched by SuppliersPage.
final suppliersProvider = FutureProvider<List<Supplier>>((ref) async {
  final db = ref.watch(databaseProvider);
  return db.select(db.suppliers).get();
});

class SupplierService {
  final AppDatabase db;
  SupplierService(this.db);

  Future<int> addSupplier({
    required String name,
    String? phone,
    String? email,
  }) async {
    return db.into(db.suppliers).insert(
          SuppliersCompanion.insert(
            name: name,
            phone: Value(phone),
            email: Value(email),
          ),
        );
  }

  Future<bool> updateSupplier({
    required int id,
    required String name,
    String? phone,
    String? email,
  }) async {
    final rowsAffected =
        await (db.update(db.suppliers)..where((s) => s.id.equals(id))).write(
      SuppliersCompanion(
        name: Value(name),
        phone: Value(phone),
        email: Value(email),
      ),
    );
    return rowsAffected > 0;
  }

  Future<void> deleteSupplier(int id) async {
    await (db.delete(db.suppliers)..where((s) => s.id.equals(id))).go();
  }

  // --- ADDED: Pay Supplier ---
  Future<void> paySupplier({
    required int supplierId,
    required double amount,
  }) async {
    await db.transaction(() async {
      // 1. Find supplier and reduce balance
      final supplier = await (db.select(db.suppliers)
            ..where((s) => s.id.equals(supplierId)))
          .getSingle();

      final newBalance = supplier.outstandingBalance - amount;
      await (db.update(db.suppliers)..where((s) => s.id.equals(supplierId)))
          .write(
        SuppliersCompanion(
          outstandingBalance: Value(newBalance < 0 ? 0 : newBalance),
        ),
      );

      // 2. Log the payment
      await db.into(db.supplierPayments).insert(
            SupplierPaymentsCompanion.insert(
              supplierId: supplierId,
              amount: amount,
              notes: const Value('Payment made to supplier'),
            ),
          );

      // 3. Deduct money from Cash Register
      final activeSession = await (db.select(db.cashRegisterSessions)
            ..where((s) => s.closedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

      if (activeSession != null) {
        await (db.update(db.cashRegisterSessions)
              ..where((s) => s.id.equals(activeSession.id)))
            .write(
          CashRegisterSessionsCompanion(
            expectedCash: Value(activeSession.expectedCash - amount),
          ),
        );
      }
    });
  }
}
