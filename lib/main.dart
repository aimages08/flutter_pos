import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart'; // Needed for Value()
import 'app.dart';
import 'core/database/app_database.dart';
import 'core/database/seeder.dart';
import 'core/utils/auto_backup.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AutoBackupService.runStartupBackup();

  final db = AppDatabase();
  try {
    final users = await db.select(db.users).get();

    // If fresh install, create the Admin Role and Admin User
    if (users.isEmpty) {
      // 1. Create the Admin Role with 'all' permissions
      await db.into(db.roles).insert(
            RolesCompanion.insert(
              id: 'admin',
              name: 'Administrator',
              permissions: 'all',
            ),
          );

      // 2. Create the Admin User linked to that role
      final adminHash =
          "8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918"; // SHA-256 for 'admin'
      await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'System Admin',
              email: 'admin@flutterpos.com',
              passwordHash: adminHash,
              roleId: 'admin',
            ),
          );

      // 3. (Optional) Create a default Cashier role for future employees
      await db.into(db.roles).insert(
            RolesCompanion.insert(
              id: 'cashier',
              name: 'Cashier',
              permissions: 'pos,sales', // Limited permissions
            ),
          );
    }
  } catch (e) {
    debugPrint('Database init error: $e');
  }

  runApp(const ProviderScope(child: FlutterPosApp()));
}
