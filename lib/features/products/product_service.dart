import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'csv_service.dart'; // <-- ADDED IMPORT

final productServiceProvider = Provider<ProductService>((ref) {
  return ProductService(ref.watch(databaseProvider));
});

// --- ADDED: Provider for the CSV service ---
final csvServiceProvider = Provider<CsvService>((ref) {
  return CsvService(ref.watch(databaseProvider));
});

class ProductService {
  final AppDatabase db;

  ProductService(this.db);

  Future<int> addProduct({
    required String name,
    String? sku,
    String? barcode,
    int? categoryId,
    required double purchasePrice,
    required double sellingPrice,
    required int stockQuantity,
    required int minStockAlert,
    String unitOfMeasure = 'Piece',
    double taxRate = 0.0,
    DateTime? expiryDate,
  }) async {
    return db.into(db.products).insert(
          ProductsCompanion.insert(
            name: name,
            sku: Value(sku),
            barcode: Value(barcode),
            categoryId: Value(categoryId),
            purchasePrice: Value(purchasePrice),
            sellingPrice: Value(sellingPrice),
            stockQuantity: Value(stockQuantity),
            minStockAlert: Value(minStockAlert),
            unitOfMeasure: Value(unitOfMeasure),
            taxRate: Value(taxRate),
            expiryDate: Value(expiryDate),
          ),
        );
  }

  Future<bool> updateProduct({
    required int id,
    required String name,
    String? sku,
    String? barcode,
    int? categoryId,
    required double purchasePrice,
    required double sellingPrice,
    required int stockQuantity,
    required int minStockAlert,
    String unitOfMeasure = 'Piece',
    double taxRate = 0.0,
    DateTime? expiryDate,
  }) async {
    final rowsAffected =
        await (db.update(db.products)..where((p) => p.id.equals(id))).write(
      ProductsCompanion(
        name: Value(name),
        sku: sku == null ? const Value.absent() : Value(sku),
        barcode: barcode == null ? const Value.absent() : Value(barcode),
        categoryId:
            categoryId == null ? const Value.absent() : Value(categoryId),
        purchasePrice: Value(purchasePrice),
        sellingPrice: Value(sellingPrice),
        stockQuantity: Value(stockQuantity),
        minStockAlert: Value(minStockAlert),
        unitOfMeasure: Value(unitOfMeasure),
        taxRate: Value(taxRate),
        expiryDate:
            expiryDate == null ? const Value.absent() : Value(expiryDate),
      ),
    );
    return rowsAffected > 0;
  }

  Future<void> deleteProduct(int id) async {
    // Soft delete: just mark it as inactive so past sales history is preserved
    await (db.update(db.products)..where((p) => p.id.equals(id)))
        .write(const ProductsCompanion(isActive: Value(false)));
  }

  Future<void> adjustStock({
    required Product product,
    required int adjustmentQty,
    required String reason,
  }) async {
    await db.transaction(() async {
      final newStock = product.stockQuantity + adjustmentQty;

      await (db.update(db.products)..where((p) => p.id.equals(product.id)))
          .write(ProductsCompanion(stockQuantity: Value(newStock)));

      await db.into(db.inventoryMovements).insert(
            InventoryMovementsCompanion.insert(
              productId: product.id,
              type: adjustmentQty > 0 ? 'Addition' : 'Removal',
              quantity: adjustmentQty.toDouble(),
              reason: Value(reason),
            ),
          );
    });
  }
}
