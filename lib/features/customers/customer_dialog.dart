import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';
import '../../core/database/app_database.dart';
import 'customer_service.dart';

class CustomerDialog extends ConsumerStatefulWidget {
  final Customer? customer;

  const CustomerDialog({super.key, this.customer});

  @override
  ConsumerState<CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends ConsumerState<CustomerDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _balanceCtrl; // ADDED

  bool _saving = false;
  String? _error;

  bool get isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.customer?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.customer?.phone ?? '');
    _emailCtrl = TextEditingController(text: widget.customer?.email ?? '');

    // ADDED: Initialize balance
    _balanceCtrl = TextEditingController(
      text: (widget.customer?.openingBalance ?? 0.0).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _balanceCtrl.dispose(); // ADDED
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Customer name is required.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final service = ref.read(customerServiceProvider);

      // ADDED: Parse the balance from text field
      final double balance = double.tryParse(_balanceCtrl.text.trim()) ?? 0.0;

      if (isEditing) {
        await service.updateCustomer(
          id: widget.customer!.id,
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
          openingBalance: balance, // ADDED
        );
      } else {
        await service.addCustomer(
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
          openingBalance: balance, // ADDED
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = 'Failed to save: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Edit Customer' : 'Add Customer',
                style: AppTypography.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppInput(
                label: 'Full Name *',
                controller: _nameCtrl,
                hint: 'e.g. John Doe',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppInput(
                label: 'Phone Number',
                controller: _phoneCtrl,
                hint: '+1 234 567 8900',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppInput(
                label: 'Email Address',
                controller: _emailCtrl,
                hint: 'john@example.com',
                keyboardType: TextInputType.emailAddress,
              ),

              // ADDED: Opening Balance Input
              const SizedBox(height: AppSpacing.sm),
              AppInput(
                label: 'Opening Balance',
                controller: _balanceCtrl,
                hint: '0.00',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),

              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(_error!,
                    style:
                        const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.ghost,
                      onPressed: _saving ? null : () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppButton(
                      label: _saving ? 'Saving...' : 'Save',
                      isLoading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
