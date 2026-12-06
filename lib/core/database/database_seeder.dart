import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import 'app_database.dart';

class DatabaseSeeder {
  final AppDatabase db;
  DatabaseSeeder(this.db);

  Future<void> seed() async {
    // Check if any users exist
    final existingUsers = await db.select(db.users).get();
    if (existingUsers.isNotEmpty) return;

    debugPrint('Seeding Database: First launch detected...');

    // 1. Create Default Roles
    await db.into(db.roles).insert(
          RolesCompanion.insert(
            id: 'admin',
            name: 'Administrator',
            permissions: 'all',
          ),
        );

    await db.into(db.roles).insert(
          RolesCompanion.insert(
            id: 'cashier',
            name: 'Cashier',
            permissions: 'pos,sales,customers,returns,cash_register',
          ),
        );

    // 2. Create default Admin
    await db.into(db.users).insert(
          UsersCompanion.insert(
            name: 'System Admin',
            email: 'admin@flutterpos.com',
            passwordHash: 'admin123',
            roleId: 'admin',
          ),
        );

    // 3. Create a default Category
    final categoryId = await db.into(db.categories).insert(
          CategoriesCompanion.insert(name: 'General'),
        );

    // 4. Create a default Product
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            name: 'Sample Product',
            categoryId: Value(categoryId),
            purchasePrice: const Value(5.00),
            sellingPrice: const Value(10.00),
            stockQuantity: const Value(50),
            unitOfMeasure: const Value('Piece'),
            taxRate: const Value(0.0),
          ),
        );

    debugPrint('Seeding Complete.');
  }
}
