import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final purchaseServiceProvider = Provider<PurchaseService>((ref) {
  return PurchaseService(ref.watch(databaseProvider));
});

/// Streams all purchases, newest first.
final purchasesProvider = StreamProvider.autoDispose<List<Purchase>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.purchases)
        ..orderBy([(p) => OrderingTerm.desc(p.createdAt)]))
      .watch();
});

class PurchaseService {
  final AppDatabase db;
  PurchaseService(this.db);

  Future<int> addPurchase({
    required int supplierId,
    required List<PurchaseItem> items,
    required double totalAmount,
  }) async {
    return db.transaction(() async {
      // 1. Insert the Purchase Header
      final purchaseId = await db.into(db.purchases).insert(
            PurchasesCompanion.insert(
              referenceNumber: _makeReferenceNumber(),
              supplierId: supplierId,
              totalAmount: totalAmount,
            ),
          );

      // 2. Insert Items + Update Stock + Log Movements
      for (final item in items) {
        await db.into(db.purchaseItems).insert(
              PurchaseItemsCompanion.insert(
                purchaseId: purchaseId,
                productId: item.productId,
                quantity: item.quantity,
                unitCost: item.unitCost,
                totalCost: item.quantity * item.unitCost,
              ),
            );

        // Update Product Stock
        final product = await (db.select(db.products)
              ..where((p) => p.id.equals(item.productId)))
            .getSingle();

        final newStock = product.stockQuantity + item.quantity;
        await (db.update(db.products)..where((p) => p.id.equals(product.id)))
            .write(ProductsCompanion(stockQuantity: Value(newStock)));

        // Log Movement
        await db.into(db.inventoryMovements).insert(
              InventoryMovementsCompanion.insert(
                productId: product.id,
                type: 'Purchase',
                quantity: item.quantity.toDouble(),
                reason: const Value('Purchase from Supplier'),
              ),
            );
      }

      // 3. Update Supplier Balance (Assume it's unpaid for now, so we owe them)
      final supplier = await (db.select(db.suppliers)
            ..where((s) => s.id.equals(supplierId)))
          .getSingle();

      final newBalance = supplier.outstandingBalance + totalAmount;
      await (db.update(db.suppliers)..where((s) => s.id.equals(supplierId)))
          .write(SuppliersCompanion(outstandingBalance: Value(newBalance)));

      return purchaseId;
    });
  }

  String _makeReferenceNumber() {
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final seq = now.millisecondsSinceEpoch % 10000;
    return 'PO-$stamp-${seq.toString().padLeft(4, '0')}';
  }
}
