import 'package:flutter/material.dart';

class AppNavDestination {
  final String id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const AppNavDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

const List<AppNavDestination> appNavDestinations = [
  AppNavDestination(
      id: 'dashboard',
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard),
  AppNavDestination(
      id: 'pos',
      label: 'Point of Sale',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale),
  AppNavDestination(
      id: 'products',
      label: 'Products',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2),
  AppNavDestination(
      id: 'categories',
      label: 'Categories',
      icon: Icons.category_outlined,
      selectedIcon: Icons.category),
  AppNavDestination(
      id: 'inventory',
      label: 'Inventory',
      icon: Icons.warehouse_outlined,
      selectedIcon: Icons.warehouse),
  AppNavDestination(
      id: 'customers',
      label: 'Customers',
      icon: Icons.people_outline,
      selectedIcon: Icons.people),
  AppNavDestination(
      id: 'suppliers',
      label: 'Suppliers',
      icon: Icons.local_shipping_outlined,
      selectedIcon: Icons.local_shipping),
  AppNavDestination(
      id: 'purchases',
      label: 'Purchases',
      icon: Icons.shopping_bag_outlined,
      selectedIcon: Icons.shopping_bag),
  AppNavDestination(
      id: 'sales',
      label: 'Sales',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long),
  AppNavDestination(
      id: 'returns',
      label: 'Returns',
      icon: Icons.assignment_return_outlined,
      selectedIcon: Icons.assignment_return),
  AppNavDestination(
      id: 'expenses',
      label: 'Expenses',
      icon: Icons.money_off_outlined,
      selectedIcon: Icons.money_off),
  AppNavDestination(
      id: 'cash_register',
      label: 'Cash Register',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet),
  AppNavDestination(
      id: 'employees',
      label: 'Employees',
      icon: Icons.badge_outlined,
      selectedIcon: Icons.badge),

  // <-- ADDED THIS NEW DESTINATION -->
  AppNavDestination(
      id: 'roles',
      label: 'Roles & Permissions',
      icon: Icons.admin_panel_settings_outlined,
      selectedIcon: Icons.admin_panel_settings),

  AppNavDestination(
      id: 'reports',
      label: 'Reports',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart),
  AppNavDestination(
      id: 'settings',
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings),
  AppNavDestination(
      id: 'backup',
      label: 'Backup & Restore',
      icon: Icons.backup_outlined,
      selectedIcon: Icons.backup),
];
