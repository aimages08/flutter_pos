import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'app_database.dart';

class DatabaseSeeder {
  final AppDatabase db;
  final _random = Random();

  DatabaseSeeder(this.db);

  Future<void> seedAll() async {
    debugPrint('Starting database seed...');

    // 0. Create Default Admin Account
    final adminExists = await (db.select(db.users)
          ..where((u) => u.roleId.equals('admin')))
        .getSingleOrNull();
    if (adminExists == null) {
      final adminHash = sha256.convert(utf8.encode('admin')).toString();
      await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'System Admin',
              email: 'admin@flutterpos.com',
              passwordHash: adminHash,
              roleId: 'admin',
            ),
          );
    }

    // 1. Create Categories
    final categoryNames = [
      'Beverages',
      'Snacks',
      'Dairy',
      'Bakery',
      'Household',
      'Frozen'
    ];
    final categories = <int>[];
    for (final c in categoryNames) {
      final id = await db.into(db.categories).insert(
            CategoriesCompanion.insert(name: c),
          );
      categories.add(id);
    }

    // 2. Create 100 Products
    final productNames = [
      'Coca Cola 500ml',
      'Pepsi 1L',
      'Lays Chips',
      'Oreo Cookies',
      'Milk 1L',
      'Bread White',
      'Eggs 12pcs',
      'Butter 200g',
      'Sugar 1kg',
      'Rice 5kg',
      'Tea 500g',
      'Coffee 200g',
      'Chocolate Bar',
      'Water 1.5L',
      'Soap',
      'Shampoo 400ml',
      'Toothpaste',
      'Detergent 2kg',
      'Ice Cream 1L',
      'Frozen Pizza'
    ];

    final productIds = <int>[];
    for (int i = 0; i < 100; i++) {
      final name = '${productNames[i % productNames.length]} #${i + 1}';
      final id = await db.into(db.products).insert(
            ProductsCompanion.insert(
              name: name,
              barcode: Value('BC${1000 + i}'),
              categoryId: Value(categories[_random.nextInt(categories.length)]),
              purchasePrice:
                  Value((_random.nextDouble() * 100).roundToDouble() + 10),
              sellingPrice:
                  Value((_random.nextDouble() * 150).roundToDouble() + 50),
              stockQuantity: Value(_random.nextInt(200) + 10),
              minStockAlert: Value(_random.nextInt(20) + 5),
            ),
          );
      productIds.add(id);
    }

    // 3. Create 10 Employees (Hashed Password)
    final hashedPass = sha256.convert(utf8.encode('pass123')).toString();
    for (int i = 1; i <= 10; i++) {
      await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'Employee $i',
              email: 'employee$i@umarpos.com',
              passwordHash: hashedPass,
              roleId: 'cashier',
            ),
          );
    }

    // 4. Create 1000 Sales
    for (int i = 0; i < 1000; i++) {
      final saleTotal = _random.nextDouble() * 500 + 50;
      final saleId = await db.into(db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: 'INV-SEED-${i + 1}',
              userId: 1,
              subtotal: saleTotal,
              total: saleTotal,
              paymentMethod: ['Cash', 'Card', 'Credit'][_random.nextInt(3)],
            ),
          );

      final itemCount = _random.nextInt(4) + 1;
      for (int j = 0; j < itemCount; j++) {
        final productId = productIds[_random.nextInt(productIds.length)];
        final qty = _random.nextInt(3) + 1;
        await db.into(db.saleItems).insert(
              SaleItemsCompanion.insert(
                saleId: saleId,
                productId: productId,
                quantity: qty,
                unitPrice: 100,
                totalPrice: qty * 100,
              ),
            );
      }
    }

    debugPrint('Seed complete!');
  }
}
