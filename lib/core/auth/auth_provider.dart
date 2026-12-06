import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';

// Holds the current role's permission string ('all' or 'pos,sales,...')
final currentPermissionsProvider = StateProvider<String>((ref) => '');

class AuthNotifier extends StateNotifier<User?> {
  final Ref ref;
  AuthNotifier(this.ref) : super(null) {
    _loadSession();
  }

  // Check if there is a saved user ID in SharedPreferences
  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUserId = prefs.getInt('logged_in_user_id');

    if (savedUserId != null) {
      final db = ref.read(databaseProvider);
      final user = await (db.select(db.users)
            ..where((u) => u.id.equals(savedUserId)))
          .getSingleOrNull();

      if (user != null) {
        state = user;
        // Load permissions
        final role = await (db.select(db.roles)
              ..where((r) => r.id.equals(user.roleId)))
            .getSingleOrNull();
        ref.read(currentPermissionsProvider.notifier).state =
            role?.permissions ?? '';
      }
    }
  }

  Future<void> login(User user) async {
    state = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('logged_in_user_id', user.id);

    final db = ref.read(databaseProvider);
    final role = await (db.select(db.roles)
          ..where((r) => r.id.equals(user.roleId)))
        .getSingleOrNull();
    ref.read(currentPermissionsProvider.notifier).state =
        role?.permissions ?? '';
  }

  Future<void> logout() async {
    state = null;
    ref.read(currentPermissionsProvider.notifier).state = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('logged_in_user_id'); // Clear saved session
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, User?>((ref) {
  return AuthNotifier(ref);
});
