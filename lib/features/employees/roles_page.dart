import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_header.dart';
import 'role_dialog.dart';
import 'roles_service.dart';

class RolesPage extends ConsumerWidget {
  const RolesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rolesAsync = ref.watch(rolesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Roles & Permissions',
            subtitle: 'Create custom roles and control what each can access.',
            trailing: AppButton(
              label: 'New Role',
              icon: Icons.add,
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const RoleDialog(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          rolesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (roles) => AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final r in roles)
                    ListTile(
                      title: Text(r.name),
                      subtitle: Text(
                        r.permissions == 'all'
                            ? 'Full Access'
                            : '${r.permissions.split(',').where((s) => s.isNotEmpty).length} permissions',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () => showDialog(
                              context: context,
                              builder: (_) => RoleDialog(roleToEdit: r),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                size: 20, color: AppColors.danger),
                            onPressed: r.id == 'admin'
                                ? null
                                : () async {
                                    try {
                                      await ref
                                          .read(rolesServiceProvider)
                                          .deleteRole(r.id);
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(
                                          content: Text(e.toString()),
                                          backgroundColor: AppColors.danger,
                                        ));
                                      }
                                    }
                                  },
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
