import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/auth/auth_provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../features/settings/settings_providers.dart'; // <-- ADDED THIS IMPORT
import 'nav_destination.dart';
import 'app_shell.dart';

class AppSidebar extends ConsumerWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool collapsed;
  final VoidCallback onToggle;

  const AppSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.collapsed,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final permissions = ref.watch(currentPermissionsProvider);

    // <-- ADDED THIS LINE: Watch the store name -->
    final storeName = ref.watch(storeNameProvider);

    final allowedDestinations = permissions == 'all'
        ? appNavDestinations
        : appNavDestinations.where((d) => permissions.contains(d.id)).toList();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: collapsed ? 76 : 240,
      color: AppColors.sidebar,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.lg),
          // Logo / Brand
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                const Icon(Icons.storefront, color: Colors.white, size: 28),
                if (!collapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      // <-- CHANGED THIS LINE: Use storeName instead of hardcoded text -->
                      storeName.isEmpty ? 'Flutter POS' : storeName,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleLarge.copyWith(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Navigation Items
          Expanded(
            child: ListView.builder(
              itemCount: allowedDestinations.length,
              itemBuilder: (context, i) {
                final d = allowedDestinations[i];
                final selected = i == selectedIndex;
                return Tooltip(
                  message: collapsed ? d.label : '',
                  child: InkWell(
                    onTap: () => onSelected(i),
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Row(
                        mainAxisAlignment: collapsed
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: [
                          Icon(
                            selected ? d.selectedIcon : d.icon,
                            color: selected ? Colors.white : Colors.white70,
                            size: 22,
                          ),
                          if (!collapsed) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                d.label,
                                style: TextStyle(
                                  color:
                                      selected ? Colors.white : Colors.white70,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // User Profile / Logout
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                if (!collapsed) ...[
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          (user?.name ?? 'U')[0].toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          user?.name ?? 'Guest',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                // LOGOUT BUTTON
                IconButton(
                  tooltip: 'Logout',
                  onPressed: () async {
                    await ref.read(authProvider.notifier).logout();
                    ref.read(navIndexProvider.notifier).state = 0;
                  },
                  icon:
                      const Icon(Icons.logout, color: Colors.white70, size: 20),
                ),

                IconButton(
                  tooltip: collapsed ? 'Expand' : 'Collapse',
                  onPressed: onToggle,
                  icon: Icon(
                    collapsed ? Icons.chevron_right : Icons.chevron_left,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
