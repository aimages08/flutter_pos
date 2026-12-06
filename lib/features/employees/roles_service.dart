import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

final rolesServiceProvider = Provider<RolesService>((ref) {
  return RolesService(ref.watch(databaseProvider));
});

final rolesProvider = StreamProvider.autoDispose<List<Role>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.roles)..orderBy([(r) => OrderingTerm.asc(r.name)]))
      .watch();
});

class RolesService {
  final AppDatabase db;
  RolesService(this.db);

  Future<String> addRole({
    required String name,
    required List<String> permissions,
  }) async {
    // Generate a clean id from the name
    final id = name
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    await db.into(db.roles).insert(
          RolesCompanion.insert(
            id: id,
            name: name,
            permissions: permissions.join(','),
          ),
        );
    return id;
  }

  Future<void> updateRole({
    required String id,
    required String name,
    required List<String> permissions,
  }) async {
    await (db.update(db.roles)..where((r) => r.id.equals(id))).write(
      RolesCompanion(
        name: Value(name),
        permissions: Value(permissions.join(',')),
      ),
    );
  }

  Future<void> deleteRole(String id) async {
    if (id == 'admin') {
      throw Exception('The Administrator role cannot be deleted.');
    }
    final employeesWithRole =
        await (db.select(db.users)..where((u) => u.roleId.equals(id))).get();
    if (employeesWithRole.isNotEmpty) {
      throw Exception(
          'Cannot delete: ${employeesWithRole.length} employee(s) are using this role.');
    }
    await (db.delete(db.roles)..where((r) => r.id.equals(id))).go();
  }
}
