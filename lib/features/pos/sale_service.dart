import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final saleServiceProvider = Provider<SaleService>((ref) {
  return SaleService(ref.watch(databaseProvider));
});

class SaleLine {
  final int productId;
  final String name;
  final double unitPrice;
  final int quantity;
  SaleLine({
    required this.productId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
  });
  double get total => unitPrice * quantity;
}

class SaleService {
  final AppDatabase db;
  SaleService(this.db);

  /// Saves the whole cart atomically. Returns the new sale id.
  Future<int> checkout({
    required List<SaleLine> lines,
    required double subtotal,
    required double discount,
    required double tax,
    required double total,
    required String paymentMethod, // 'Cash' | 'Card'
    int? customerId,
  }) async {
    return db.transaction(() async {
      // 1. Insert sale header
      final saleId = await db.into(db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: _makeInvoiceNumber(),
              customerId: Value(customerId),
              userId: 1,
              subtotal: subtotal,
              discount: Value(discount),
              tax: Value(tax),
              total: total,
              paymentMethod: paymentMethod,
            ),
          );

      // 2. Insert each line + decrement stock + log movement
      for (final l in lines) {
        await db.into(db.saleItems).insert(
              SaleItemsCompanion.insert(
                saleId: saleId,
                productId: l.productId,
                quantity: l.quantity,
                unitPrice: l.unitPrice,
                totalPrice: l.total,
              ),
            );

        await (db.update(db.products)..where((p) => p.id.equals(l.productId)))
            .write(
          ProductsCompanion(
            stockQuantity: Value(
              await _currentStock(l.productId) - l.quantity,
            ),
          ),
        );

        await db.into(db.inventoryMovements).insert(
              InventoryMovementsCompanion.insert(
                productId: l.productId,
                type: 'Sale',
                quantity: -l.quantity.toDouble(),
                reason: Value('Invoice #$saleId'),
              ),
            );
      }

      return saleId;
    });
  }

  Future<int> _currentStock(int productId) async {
    final row = await (db.select(db.products)
          ..where((p) => p.id.equals(productId)))
        .getSingle();
    return row.stockQuantity;
  }

  String _makeInvoiceNumber() {
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final seq = now.millisecondsSinceEpoch % 10000;
    return 'INV-$stamp-${seq.toString().padLeft(4, '0')}';
  }
}
