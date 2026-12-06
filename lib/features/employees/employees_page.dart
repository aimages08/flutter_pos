import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/status_badge.dart';
import 'employee_dialog.dart';
import 'employee_service.dart';

class EmployeesPage extends ConsumerStatefulWidget {
  const EmployeesPage({super.key});

  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends ConsumerState<EmployeesPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final employeesAsync = ref.watch(employeesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Employees',
            subtitle: 'Staff accounts, roles and permissions.',
            trailing: AppButton(
              label: 'New Employee',
              icon: Icons.add,
              onPressed: () => _openEmployeeDialog(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          employeesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allEmployees) {
              if (allEmployees.isEmpty) {
                return const Center(child: Text('No employees yet.'));
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allEmployees.length / _itemsPerPage).ceil();
              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex =
                  (startIndex + _itemsPerPage > allEmployees.length)
                      ? allEmployees.length
                      : startIndex + _itemsPerPage;

              final paginatedEmployees =
                  allEmployees.sublist(startIndex, endIndex);

              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    // List of Employees
                    for (final u in paginatedEmployees)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: AppColors.border, width: 0.5)),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: u.roleId == 'admin'
                                  ? AppColors.primary.withValues(alpha: 0.1)
                                  : AppColors.textSecondary
                                      .withValues(alpha: 0.1),
                              child: Text(
                                u.name.substring(0, 1).toUpperCase(),
                                style: TextStyle(
                                  color: u.roleId == 'admin'
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(u.name,
                                      style: AppTypography.titleMedium),
                                  Text(u.email, style: AppTypography.bodySmall),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: u.roleId.toUpperCase(),
                              tone: u.roleId == 'admin'
                                  ? StatusTone.info
                                  : StatusTone.neutral,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 20, color: AppColors.danger),
                              tooltip: 'Delete',
                              onPressed: () => _confirmDelete(context, ref, u),
                            ),
                          ],
                        ),
                      ),

                    // --- PAGINATION CONTROLS ---
                    if (totalPages > 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Showing ${startIndex + 1}-$endIndex of ${allEmployees.length} employees',
                              style: AppTypography.bodySmall,
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.chevron_left),
                                  tooltip: 'Previous Page',
                                  onPressed: _currentPage > 0
                                      ? () => setState(() => _currentPage--)
                                      : null,
                                ),
                                Text(
                                  'Page ${_currentPage + 1} of $totalPages',
                                  style: AppTypography.bodyMedium,
                                ),
                                IconButton(
                                  icon: const Icon(Icons.chevron_right),
                                  tooltip: 'Next Page',
                                  onPressed: _currentPage < totalPages - 1
                                      ? () => setState(() => _currentPage++)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openEmployeeDialog(BuildContext context, WidgetRef ref) async {
    // EMPLOYEES-PERMISSION REQUIRED
    try {
      requirePermission(ref, Perm.employees);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
        );
      }
      return;
    }

    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const EmployeeDialog(),
    );

    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Employee added!'),
            backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, dynamic user) async {
    // EMPLOYEES-PERMISSION REQUIRED
    try {
      requirePermission(ref, Perm.employees);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
        );
      }
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Employee?'),
        content: Text('Are you sure you want to remove "${user.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(employeeServiceProvider).deleteEmployee(user.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Employee deleted.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(e.toString()), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }
}
