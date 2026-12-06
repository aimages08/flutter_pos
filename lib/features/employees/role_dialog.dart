import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';
import '../../shell/nav_destination.dart';
import 'roles_service.dart';

class RoleDialog extends ConsumerStatefulWidget {
  final Role? roleToEdit;
  const RoleDialog({super.key, this.roleToEdit});

  @override
  ConsumerState<RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends ConsumerState<RoleDialog> {
  late final TextEditingController _nameCtrl;
  late final Set<String> _selectedPermissions;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.roleToEdit?.name ?? '');
    _selectedPermissions = widget.roleToEdit != null
        ? widget.roleToEdit!.permissions
            .split(',')
            .where((s) => s.isNotEmpty)
            .toSet()
        : {};
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Role name is required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final service = ref.read(rolesServiceProvider);
      if (widget.roleToEdit == null) {
        await service.addRole(
            name: name, permissions: _selectedPermissions.toList());
      } else {
        await service.updateRole(
          id: widget.roleToEdit!.id,
          name: name,
          permissions: _selectedPermissions.toList(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.roleToEdit?.id == 'admin';

    return AlertDialog(
      title: Text(widget.roleToEdit == null ? 'New Role' : 'Edit Role'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // FIXED: Wrapped in IgnorePointer so it compiles and locks the admin name
              IgnorePointer(
                ignoring: isAdmin,
                child: AppInput(
                  label: 'Role Name',
                  controller: _nameCtrl,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Permissions',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              if (isAdmin)
                const Text(
                  'Administrator always has full access.',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else
                ...appNavDestinations.map((d) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(d.label),
                      value: _selectedPermissions.contains(d.id),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedPermissions.add(d.id);
                          } else {
                            _selectedPermissions.remove(d.id);
                          }
                        });
                      },
                    )),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        AppButton(
          label: _isSaving ? 'Saving...' : 'Save Role',
          isLoading: _isSaving,
          onPressed: _save,
        ),
      ],
    );
  }
}
