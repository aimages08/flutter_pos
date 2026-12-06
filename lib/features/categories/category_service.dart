import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService(ref.watch(databaseProvider));
});

class CategoryService {
  final AppDatabase db;
  CategoryService(this.db);

  Future<int> addCategory(String name) async {
    return db.into(db.categories).insert(
          CategoriesCompanion.insert(name: name),
        );
  }

  Future<bool> updateCategory(int id, String name) async {
    final rowsAffected = await (db.update(db.categories)
          ..where((c) => c.id.equals(id)))
        .write(CategoriesCompanion(name: Value(name)));
    return rowsAffected > 0;
  }

  Future<void> deleteCategory(int id) async {
    // Before deleting, we should set any products in this category to null
    await (db.update(db.products)..where((p) => p.categoryId.equals(id)))
        .write(const ProductsCompanion(categoryId: Value(null)));

    await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
  }
}
