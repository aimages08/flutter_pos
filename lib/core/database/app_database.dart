import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Users,
  Roles,
  Categories,
  Products,
  Customers,
  CustomerPayments,
  Suppliers,
  SupplierPayments,
  Sales,
  SaleItems,
  Purchases,
  PurchaseItems,
  InventoryMovements,
  Expenses,
  CashRegisterSessions,
  ReturnsLog,
])
class AppDatabase extends _$AppDatabase {
  // --- SINGLETON PATTERN ---
  AppDatabase._internal() : super(_openConnection());

  static final AppDatabase _instance = AppDatabase._internal();

  factory AppDatabase() => _instance;
  // --------------------------

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async => m.createAll(),
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.drop(users);
          await m.create(users);
          await m.create(roles);
        }
        if (from < 4) {
          await m.addColumn(products, products.unitOfMeasure);
          await m.addColumn(products, products.taxRate);
          await m.addColumn(products, products.expiryDate);
        }
        if (from < 5) {
          await m.addColumn(customers, customers.openingBalance);
        }
        if (from < 6) {
          await m.createTable(customerPayments);
        }
        if (from < 7) {
          await m.createTable(supplierPayments);
        }
        if (from < 8) {
          await m.addColumn(saleItems, saleItems.purchasePriceSnapshot);
        }
        if (from < 9) {
          await m.createTable(returnsLog);
        }
      },
    );
  }

  // --- CORE FIX: ADD DEFAULT ROLES ON STARTUP ---
  Future<void> addDefaultRoles() async {
    // 1. Ensure Admin Role exists
    final adminRole = await (select(roles)..where((r) => r.id.equals('admin')))
        .getSingleOrNull();
    if (adminRole == null) {
      await into(roles).insert(
        RolesCompanion.insert(
          id: 'admin',
          name: 'Administrator',
          permissions: 'all',
        ),
      );
    }

    // 2. Ensure Cashier Role exists
    final cashierRole = await (select(roles)
          ..where((r) => r.id.equals('cashier')))
        .getSingleOrNull();
    if (cashierRole == null) {
      await into(roles).insert(
        RolesCompanion.insert(
          id: 'cashier',
          name: 'Cashier',
          permissions: 'pos,sales', // Cashier gets limited access
        ),
      );
    }

    // 3. Ensure the Admin user is linked to the Admin role
    final adminUser = await (select(users)
          ..where((u) => u.email.equals('admin@flutterpos.com')))
        .getSingleOrNull();
    if (adminUser != null && adminUser.roleId != 'admin') {
      await (update(users)..where((u) => u.id.equals(adminUser.id)))
          .write(UsersCompanion(roleId: const Value('admin')));
    }
  }
  // ----------------------------------------------

  // --- AUTH ---
  Future<Role?> getUserRole(String roleId) async {
    return (select(roles)..where((t) => t.id.equals(roleId))).getSingleOrNull();
  }

  // --- DASHBOARD QUERIES ---
  Future<int> getProductCount() async {
    final count = products.id.count();
    final query = selectOnly(products)..addColumns([count]);
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }

  Future<double> getTotalSales() async {
    final sum = sales.total.sum();
    final query = selectOnly(sales)..addColumns([sum]);
    final result = await query.getSingle();
    return result.read(sum) ?? 0.0;
  }

  Future<List<Product>> getLowStockProducts() async {
    return (select(products)
          ..where((t) => t.stockQuantity.isSmallerOrEqual(t.minStockAlert))
          ..limit(5))
        .get();
  }

  Future<List<Sale>> getRecentSales() async {
    return (select(sales)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(5))
        .get();
  }

  // --- POS QUERIES ---
  Future<int> completeSale({
    required List<SaleItemsCompanion> items,
    required double total,
    required String paymentMethod,
    required int userId,
    int? customerId,
  }) async {
    return await transaction(() async {
      for (var item in items) {
        final product = await (select(products)
              ..where((t) => t.id.equals(item.productId.value)))
            .getSingle();

        if (product.stockQuantity < item.quantity.value) {
          throw Exception(
              'Not enough stock for ${product.name}. Available: ${product.stockQuantity}, Requested: ${item.quantity.value}');
        }
      }

      final saleId = await into(sales).insert(
        SalesCompanion.insert(
          invoiceNumber: 'INV-${DateTime.now().millisecondsSinceEpoch}',
          userId: userId,
          customerId: Value(customerId),
          subtotal: total,
          total: total,
          paymentMethod: paymentMethod,
        ),
      );

      for (var item in items) {
        await into(saleItems).insert(item.copyWith(saleId: Value(saleId)));
        final product = await (select(products)
              ..where((t) => t.id.equals(item.productId.value)))
            .getSingle();
        await update(products).replace(
          product.copyWith(
            stockQuantity: product.stockQuantity - item.quantity.value,
          ),
        );
      }

      if (customerId != null && paymentMethod.toLowerCase() == 'credit') {
        final customer = await (select(customers)
              ..where((c) => c.id.equals(customerId)))
            .getSingle();
        await update(customers).replace(
          customer.copyWith(
            outstandingBalance: customer.outstandingBalance + total,
          ),
        );
      }

      if (paymentMethod.toLowerCase() == 'cash') {
        final activeSession = await (select(cashRegisterSessions)
              ..where((s) => s.closedAt.isNull())
              ..limit(1))
            .getSingleOrNull();

        if (activeSession != null) {
          await update(cashRegisterSessions).replace(
            activeSession.copyWith(
              expectedCash: activeSession.expectedCash + total,
            ),
          );
        }
      }

      return saleId;
    });
  }

  // --- SUPPLIER QUERIES ---
  Future<List<Supplier>> getAllSuppliers() async {
    return await select(suppliers).get();
  }

  Future<int> addSupplier(String name, String phone, String email) async {
    return await into(suppliers).insert(
      SuppliersCompanion.insert(
        name: name,
        phone: Value(phone),
        email: Value(email),
      ),
    );
  }

  Future<void> updateSupplier(Supplier supplier) async {
    await update(suppliers).replace(supplier);
  }

  Future<void> deleteSupplier(int id) async {
    await (delete(suppliers)..where((t) => t.id.equals(id))).go();
  }

  // --- CUSTOMER QUERIES ---
  Future<List<Customer>> getAllCustomers() async {
    return await select(customers).get();
  }

  Future<int> addCustomer(
      String name, String phone, String email, double openingBalance) async {
    return await into(customers).insert(
      CustomersCompanion.insert(
        name: name,
        phone: Value(phone),
        email: Value(email),
        openingBalance: Value(openingBalance),
      ),
    );
  }

  Future<void> updateCustomer(Customer customer) async {
    await update(customers).replace(customer);
  }

  Future<void> deleteCustomer(int id) async {
    await (delete(customers)..where((t) => t.id.equals(id))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'flutter_pos_v3.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
