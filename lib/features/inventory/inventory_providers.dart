import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../products/product_providers.dart';

class InventoryStats {
  final int totalItems;
  final double totalValue;
  final int lowStockCount;

  InventoryStats({
    required this.totalItems,
    required this.totalValue,
    required this.lowStockCount,
  });
}

final inventoryStatsProvider = Provider<InventoryStats>((ref) {
  final productsAsync = ref.watch(productsProvider);

  return productsAsync.maybeWhen(
    data: (products) {
      int totalItems = 0;
      double totalValue = 0;
      int lowStockCount = 0;

      for (final p in products) {
        totalItems += p.stockQuantity;
        // Inventory value is based on what we paid for it (purchase price)
        totalValue += (p.stockQuantity * p.purchasePrice);
        if (p.stockQuantity <= p.minStockAlert) {
          lowStockCount++;
        }
      }

      return InventoryStats(
        totalItems: totalItems,
        totalValue: totalValue,
        lowStockCount: lowStockCount,
      );
    },
    orElse: () =>
        InventoryStats(totalItems: 0, totalValue: 0, lowStockCount: 0),
  );
});
