import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Streams all sales, newest first.
final salesHistoryProvider = StreamProvider.autoDispose<List<Sale>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.sales)..orderBy([(s) => OrderingTerm.desc(s.createdAt)]))
      .watch();
});

/// Fetches the items for a specific sale ID.
final saleItemsProvider =
    FutureProvider.family.autoDispose<List<SaleItem>, int>((ref, saleId) async {
  final db = ref.watch(databaseProvider);
  return (db.select(db.saleItems)..where((s) => s.saleId.equals(saleId))).get();
});

/// Fetches the products so we can get the names for the receipt.
final receiptProductsProvider =
    FutureProvider.family.autoDispose<List<Product>, int>((ref, saleId) async {
  final db = ref.watch(databaseProvider);
  final items = await ref.watch(saleItemsProvider(saleId).future);

  if (items.isEmpty) return [];

  final productIds = items.map((e) => e.productId).toList();
  return (db.select(db.products)..where((p) => p.id.isIn(productIds))).get();
});
