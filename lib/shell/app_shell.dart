import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../features/backup/backup_page.dart';
import '../features/cash_register/cash_register_page.dart';
import '../features/categories/categories_page.dart';
import '../features/customers/customers_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/employees/employees_page.dart';
import '../features/employees/roles_page.dart'; // <-- ADDED IMPORT
import '../features/expenses/expenses_page.dart';
import '../features/inventory/inventory_page.dart';
import '../features/pos/pos_page.dart';
import '../features/products/products_page.dart';
import '../features/purchases/purchases_page.dart';
import '../features/reports/reports_page.dart';
import '../features/returns/returns_page.dart';
import '../features/sales/sales_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/settings_providers.dart';
import '../features/suppliers/suppliers_page.dart';
import '../core/auth/auth_provider.dart';
import 'nav_destination.dart';
import 'sidebar.dart';

final navIndexProvider = StateProvider<int>((ref) => 0);
final sidebarCollapsedProvider = StateProvider<bool>((ref) => false);

final Map<String, WidgetBuilder> appPageBuilders = {
  'Dashboard': (_) => const DashboardPage(),
  'Point of Sale': (_) => const PosPage(),
  'Products': (_) => const ProductsPage(),
  'Categories': (_) => const CategoriesPage(),
  'Inventory': (_) => const InventoryPage(),
  'Customers': (_) => const CustomersPage(),
  'Suppliers': (_) => const SuppliersPage(),
  'Purchases': (_) => const PurchasesPage(),
  'Sales': (_) => const SalesPage(),
  'Returns': (_) => const ReturnsPage(),
  'Expenses': (_) => const ExpensesPage(),
  'Cash Register': (_) => const CashRegisterPage(),
  'Employees': (_) => const EmployeesPage(),
  'Roles & Permissions': (_) => const RolesPage(), // <-- ADDED THIS ROUTE
  'Reports': (_) => const ReportsPage(),
  'Settings': (_) => const SettingsPage(),
  'Backup & Restore': (_) => const BackupPage(),
};

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scaffoldKey = GlobalKey<ScaffoldState>();
    final index = ref.watch(navIndexProvider);
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final width = MediaQuery.of(context).size.width;
    final permissions = ref.watch(currentPermissionsProvider);

    final isMobile = width < 720;
    final isTablet = width >= 720 && width < 1100;

    final permSet = permissions
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final allowedDestinations = permissions == 'all'
        ? appNavDestinations
        : appNavDestinations
            .where((d) => permSet.contains(d.id.trim().toLowerCase()))
            .toList();

    if (allowedDestinations.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No permissions assigned. Contact Admin.'),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final safeIndex = index.clamp(0, allowedDestinations.length - 1);
    if (safeIndex != index) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref.read(navIndexProvider.notifier).state = safeIndex;
      });
    }

    final currentDestination = allowedDestinations[safeIndex];
    final currentPage =
        appPageBuilders[currentDestination.label]?.call(context) ??
            const SizedBox();

    void onSelect(int i) => ref.read(navIndexProvider.notifier).state = i;

    return Scaffold(
      key: scaffoldKey,
      drawer: isMobile
          ? Drawer(
              backgroundColor: AppColors.sidebar,
              width: 260,
              child: SafeArea(
                child: AppSidebar(
                  selectedIndex: safeIndex,
                  onSelected: (i) {
                    onSelect(i);
                    Navigator.of(context).pop();
                  },
                  collapsed: false,
                  onToggle: () {},
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: Row(
          children: [
            if (!isMobile && !isTablet)
              AppSidebar(
                selectedIndex: safeIndex,
                onSelected: onSelect,
                collapsed: collapsed,
                onToggle: () => ref
                    .read(sidebarCollapsedProvider.notifier)
                    .state = !collapsed,
              ),
            if (isTablet)
              _TabletRail(
                selectedIndex: safeIndex,
                onSelected: onSelect,
                allowedDestinations: allowedDestinations,
              ),
            Expanded(
              child: Column(
                children: [
                  _TopBar(
                    title: currentDestination.label,
                    isMobile: isMobile,
                    onMenuTap: () => scaffoldKey.currentState?.openDrawer(),
                  ),
                  Expanded(child: currentPage),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabletRail extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppNavDestination> allowedDestinations;

  const _TabletRail(
      {required this.selectedIndex,
      required this.onSelected,
      required this.allowedDestinations});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      color: AppColors.sidebar,
      child: ListView.builder(
        itemCount: allowedDestinations.length,
        itemBuilder: (context, i) {
          final d = allowedDestinations[i];
          final selected = i == selectedIndex;
          return Tooltip(
            message: d.label,
            child: InkWell(
              onTap: () => onSelected(i),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(
                  selected ? d.selectedIcon : d.icon,
                  color: selected ? Colors.white : Colors.white70,
                  size: 20,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  final String title;
  final bool isMobile;
  final VoidCallback onMenuTap;

  const _TopBar(
      {required this.title, required this.isMobile, required this.onMenuTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border(
            bottom: BorderSide(
                color:
                    Theme.of(context).dividerTheme.color ?? AppColors.border)),
      ),
      child: Row(
        children: [
          if (isMobile)
            IconButton(onPressed: onMenuTap, icon: const Icon(Icons.menu)),
          Expanded(child: Text(title, style: AppTypography.titleLarge)),
          IconButton(
            tooltip: isDark ? 'Light mode' : 'Dark mode',
            onPressed: () => ref.read(themeModeProvider.notifier).state =
                isDark ? ThemeMode.light : ThemeMode.dark,
            icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to log out?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref.read(authProvider.notifier).logout();
                      },
                      child: const Text('Logout',
                          style: TextStyle(color: AppColors.danger)),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.logout, color: AppColors.danger),
          ),
        ],
      ),
    );
  }
}
