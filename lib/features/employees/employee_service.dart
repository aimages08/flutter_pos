import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/hash_utils.dart'; // <-- ADDED

final employeeServiceProvider = Provider<EmployeeService>((ref) {
  return EmployeeService(ref.watch(databaseProvider));
});

/// Streams all employees.
final employeesProvider = StreamProvider.autoDispose<List<User>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.users)..orderBy([(u) => OrderingTerm.asc(u.name)]))
      .watch();
});

class EmployeeService {
  final AppDatabase db;
  EmployeeService(this.db);

  Future<int> addEmployee({
    required String name,
    required String email,
    required String password,
    required String roleId,
  }) async {
    return db.into(db.users).insert(
          UsersCompanion.insert(
            name: name,
            email: email,
            // FIXED: Hashing the password before saving
            passwordHash: hashPassword(password),
            roleId: roleId,
          ),
        );
  }

  Future<void> deleteEmployee(int id) async {
    final employee = await (db.select(db.users)..where((u) => u.id.equals(id)))
        .getSingleOrNull();

    if (employee == null) return;

    if (employee.roleId == 'admin') {
      final adminCount = await (db.select(db.users)
            ..where((u) => u.roleId.equals('admin')))
          .get();

      if (adminCount.length <= 1) {
        throw Exception('Cannot delete the last Administrator account.');
      }
    }

    await (db.delete(db.users)..where((u) => u.id.equals(id))).go();
  }
}
