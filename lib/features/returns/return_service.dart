import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final returnServiceProvider = Provider<ReturnService>((ref) {
  return ReturnService(ref.watch(databaseProvider), ref);
});

class ReturnService {
  final AppDatabase db;
  final Ref ref;

  ReturnService(this.db, this.ref);

  Future<void> processReturn({
    required Sale sale,
    required List<SaleItem> itemsToReturn,
  }) async {
    // 1. Calculate the refund amount
    final double refundTotal = itemsToReturn.fold(
      0.0,
      (sum, item) => sum + (item.unitPrice * item.quantity),
    );

    final user = ref.read(authProvider);
    if (user == null) {
      throw Exception('You must be logged in to process returns.');
    }

    await db.transaction(() async {
      // 2. Log the Return in the new ReturnsLog table
      await db.into(db.returnsLog).insert(
            ReturnsLogCompanion.insert(
              saleId: sale.id,
              userId: user.id,
              totalRefund: refundTotal,
            ),
          );

      // 3. Restock Products and Log Movements
      for (final item in itemsToReturn) {
        final product = await (db.select(db.products)
              ..where((p) => p.id.equals(item.productId)))
            .getSingleOrNull();

        if (product == null) continue; // Skip if product was deleted

        final newStock = product.stockQuantity + item.quantity;
        await (db.update(db.products)..where((p) => p.id.equals(product.id)))
            .write(ProductsCompanion(stockQuantity: Value(newStock)));

        await db.into(db.inventoryMovements).insert(
              InventoryMovementsCompanion.insert(
                productId: product.id,
                type: 'Return',
                quantity: item.quantity.toDouble(),
                reason: Value('Returned from Invoice #${sale.invoiceNumber}'),
              ),
            );
      }

      // 4. Refund Cash from the Cash Register (if it was a cash sale)
      if (sale.paymentMethod.toLowerCase() == 'cash') {
        final activeSession = await (db.select(db.cashRegisterSessions)
              ..where((s) => s.closedAt.isNull())
              ..limit(1))
            .getSingleOrNull();

        if (activeSession != null) {
          // Subtract the refund from the expected cash
          final newExpected = activeSession.expectedCash - refundTotal;
          await (db.update(db.cashRegisterSessions)
                ..where((s) => s.id.equals(activeSession.id)))
              .write(CashRegisterSessionsCompanion(
            expectedCash: Value(newExpected < 0 ? 0 : newExpected),
          ));
        }
      }

      // 5. Reduce Customer Balance (if it was a credit sale)
      if (sale.paymentMethod.toLowerCase() == 'credit' &&
          sale.customerId != null) {
        final customer = await (db.select(db.customers)
              ..where((c) => c.id.equals(sale.customerId!)))
            .getSingleOrNull();

        if (customer != null) {
          final newBalance = customer.outstandingBalance - refundTotal;
          await (db.update(db.customers)
                ..where((c) => c.id.equals(customer.id)))
              .write(CustomersCompanion(
            outstandingBalance: Value(newBalance < 0 ? 0 : newBalance),
          ));
        }
      }
    });
  }
}
