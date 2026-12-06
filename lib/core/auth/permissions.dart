import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart';

/// Permission keys used throughout the app.
/// These match the [AppNavDestination.id] values in
/// `lib/shell/nav_destination.dart`.
class Perm {
  static const all = 'all';
  static const dashboard = 'dashboard';
  static const pos = 'pos';
  static const products = 'products';
  static const categories = 'categories';
  static const inventory = 'inventory';
  static const customers = 'customers';
  static const suppliers = 'suppliers';
  static const purchases = 'purchases';
  static const sales = 'sales';
  static const returns = 'returns';
  static const expenses = 'expenses';
  static const cashRegister = 'cash_register';
  static const employees = 'employees';
  static const roles = 'roles';
  static const reports = 'reports';
  static const settings = 'settings';
  static const backup = 'backup';
}

/// True if `permissions` is `'all'` or contains `key`.
bool hasPermission(String permissions, String key) {
  if (permissions == Perm.all) return true;
  if (permissions.isEmpty) return false;
  return permissions
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .contains(key);
}

/// True if this permission string is a full admin role.
bool isAdmin(String permissions) => permissions == Perm.all;

/// Throws a user-facing exception if the logged-in user lacks [key].
/// Call this at the top of service/controller methods.
void requirePermission(WidgetRef ref, String key) {
  final perms = ref.read(currentPermissionsProvider);
  if (!hasPermission(perms, key)) {
    throw PermissionException(key);
  }
}

/// Throws if the logged-in user is not a full admin.
void requireAdmin(WidgetRef ref) {
  final perms = ref.read(currentPermissionsProvider);
  if (!isAdmin(perms)) {
    throw const PermissionException('admin');
  }
}

class PermissionException implements Exception {
  final String key;
  const PermissionException(this.key);
  @override
  String toString() => 'Permission denied. You do not have access to "$key".';
}

/// Optional widget: hides [child] unless the current user has [permission].
class PermissionGate extends ConsumerWidget {
  final String permission;
  final Widget child;
  final Widget? fallback;
  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perms = ref.watch(currentPermissionsProvider);
    return hasPermission(perms, permission)
        ? child
        : (fallback ?? const SizedBox.shrink());
  }
}
