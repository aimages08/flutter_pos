import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/database/seeder.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_input.dart';
import '../../shared/widgets/section_header.dart';
import 'settings_providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _currencyCtrl;
  late final TextEditingController _taxCtrl;

  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _currencyCtrl = TextEditingController();
    _taxCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _passwordCtrl = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nameCtrl.text = ref.read(storeNameProvider);
        _currencyCtrl.text = ref.read(currencyProvider);
        _taxCtrl.text = ref.read(taxRateProvider).toString();

        final user = ref.read(authProvider);
        if (user != null) _emailCtrl.text = user.email;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _currencyCtrl.dispose();
    _taxCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveStoreName() async {
    if (_nameCtrl.text.trim().isNotEmpty) {
      await ref
          .read(storeNameProvider.notifier)
          .updateName(_nameCtrl.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Store name updated!'),
              backgroundColor: AppColors.success),
        );
      }
    }
  }

  Future<void> _saveCurrency() async {
    final symbol = _currencyCtrl.text.trim();
    if (symbol.isNotEmpty) {
      await ref.read(currencyProvider.notifier).updateCurrency(symbol);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Currency symbol updated!'),
              backgroundColor: AppColors.success),
        );
      }
    }
  }

  Future<void> _saveTax() async {
    final rate = double.tryParse(_taxCtrl.text.trim()) ?? 0.0;
    await ref.read(taxRateProvider.notifier).updateTaxRate(rate);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Tax rate updated!'),
            backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _saveAdminCredentials() async {
    final user = ref.read(authProvider);
    if (user == null) return;

    final newEmail = _emailCtrl.text.trim();
    final newPassword = _passwordCtrl.text.trim();

    if (newEmail.isEmpty && newPassword.isEmpty) return;

    try {
      final db = ref.read(databaseProvider);
      String? hashedPassword;
      if (newPassword.isNotEmpty) {
        hashedPassword = sha256.convert(utf8.encode(newPassword)).toString();
      }

      await (db.update(db.users)..where((u) => u.id.equals(user.id))).write(
        UsersCompanion(
          email: newEmail.isNotEmpty ? Value(newEmail) : const Value.absent(),
          passwordHash: hashedPassword != null
              ? Value(hashedPassword)
              : const Value.absent(),
        ),
      );

      if (mounted) {
        _passwordCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Admin credentials updated!'),
              backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<void> _backupDatabase() async {
    try {
      final dbFolder = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(dbFolder.path, 'flutter_pos_v3.sqlite'));
      if (!await dbFile.exists()) throw Exception('Database file not found.');
      final backupPath = p.join(dbFolder.path,
          'flutter_pos_backup_${DateTime.now().millisecondsSinceEpoch}.sqlite');
      await dbFile.copy(backupPath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Backup saved to: $backupPath'),
              backgroundColor: AppColors.success,
              duration: const Duration(seconds: 5)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Backup failed: $e'),
            backgroundColor: AppColors.danger));
      }
    }
  }

  Future<void> _seedDatabase() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Seed Database?'),
        content: const Text(
            'This will add 100 products, 10 employees, and 1000 sales. This cannot be undone easily.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Seed')),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await DatabaseSeeder(ref.read(databaseProvider)).seedAll();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Database seeded successfully!'),
              backgroundColor: AppColors.success));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Error: $e'), backgroundColor: AppColors.danger));
        }
      }
    }
  }

  Future<void> _wipeDatabase() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Wipe Database?'),
        content:
            const Text('This will DELETE ALL data. This cannot be undone!'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Wipe All',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirm == true) {
      try {
        final db = ref.read(databaseProvider);
        await db.transaction(() async {
          await db.delete(db.saleItems).go();
          await db.delete(db.sales).go();
          await db.delete(db.purchaseItems).go();
          await db.delete(db.purchases).go();
          await db.delete(db.inventoryMovements).go();
          await db.delete(db.products).go();
          await db.delete(db.categories).go();
          await db.delete(db.customers).go();
          await db.delete(db.suppliers).go();
          await db.delete(db.expenses).go();
          await db.delete(db.cashRegisterSessions).go();
          await db.delete(db.users).go();
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Database wiped. Please restart the app.'),
              backgroundColor: AppColors.danger));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Error: $e'), backgroundColor: AppColors.danger));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(currencyProvider);
    ref.watch(taxRateProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final sessionTimeout = ref.watch(sessionTimeoutProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
              title: 'Settings',
              subtitle: 'Store configuration, preferences and backups.'),
          const SizedBox(height: AppSpacing.lg),

          // ── GENERAL ──
          Text('General', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                        child: AppInput(
                            label: 'Store Name', controller: _nameCtrl)),
                    const SizedBox(width: AppSpacing.md),
                    AppButton(label: 'Save', onPressed: _saveStoreName),
                  ],
                ),
                const Divider(height: AppSpacing.xl),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                        child: AppInput(
                            label: 'Currency Symbol',
                            controller: _currencyCtrl,
                            hint: 'e.g. \$, €, Rs')),
                    const SizedBox(width: AppSpacing.md),
                    AppButton(label: 'Save', onPressed: _saveCurrency),
                  ],
                ),
                const Divider(height: AppSpacing.xl),

                // TAX RATE
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppInput(
                              label: 'Global Tax Rate (%)',
                              controller: _taxCtrl,
                              hint: 'e.g. 5',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true)),
                          const SizedBox(height: 4),
                          Text('Applied automatically to all POS checkouts.',
                              style: AppTypography.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    AppButton(label: 'Save', onPressed: _saveTax),
                  ],
                ),
                const Divider(height: AppSpacing.xl),

                // PRINT BEHAVIOR (NEW)
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Receipt Printing',
                              style: AppTypography.labelMedium),
                          const SizedBox(height: 4),
                          Text('Choose how the POS handles receipts.',
                              style: AppTypography.bodySmall),
                        ],
                      ),
                    ),
                    DropdownButton<int>(
                      value: ref.watch(printBehaviorProvider),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Never Print')),
                        DropdownMenuItem(
                            value: 1, child: Text('Ask Every Time')),
                        DropdownMenuItem(value: 2, child: Text('Always Print')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          ref
                              .read(printBehaviorProvider.notifier)
                              .updateBehavior(val);
                        }
                      },
                    ),
                  ],
                ),
                const Divider(height: AppSpacing.xl),

                Row(
                  children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Dark Mode', style: AppTypography.labelMedium),
                          const SizedBox(height: 4),
                          Text('Toggle between light and dark theme.',
                              style: AppTypography.bodySmall)
                        ])),
                    Switch(
                        value: isDark,
                        onChanged: (val) => ref
                            .read(themeModeProvider.notifier)
                            .state = val ? ThemeMode.dark : ThemeMode.light),
                  ],
                ),
                const Divider(height: AppSpacing.xl),

                Row(
                  children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Session Timeout',
                              style: AppTypography.labelMedium),
                          const SizedBox(height: 4),
                          Text('Auto-logout after period of inactivity.',
                              style: AppTypography.bodySmall)
                        ])),
                    DropdownButton<int>(
                      value: sessionTimeout,
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Never')),
                        DropdownMenuItem(value: 5, child: Text('5 Minutes')),
                        DropdownMenuItem(value: 15, child: Text('15 Minutes')),
                        DropdownMenuItem(value: 30, child: Text('30 Minutes')),
                        DropdownMenuItem(value: 60, child: Text('1 Hour')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          ref
                              .read(sessionTimeoutProvider.notifier)
                              .updateTimeout(val);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── SECURITY ──
          const SizedBox(height: AppSpacing.xl),
          Text('Security', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Admin Credentials', style: AppTypography.titleMedium),
                const SizedBox(height: 4),
                Text('Update your login email and password.',
                    style: AppTypography.bodySmall),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                        child: AppInput(
                            label: 'Email Address', controller: _emailCtrl)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                        child: AppInput(
                            label: 'New Password',
                            controller: _passwordCtrl,
                            obscureText: true)),
                    const SizedBox(width: AppSpacing.md),
                    AppButton(
                        label: 'Update Login',
                        onPressed: _saveAdminCredentials),
                  ],
                ),
              ],
            ),
          ),

          // ── DATA MANAGEMENT ──
          const SizedBox(height: AppSpacing.xl),
          Text('Data Management', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Backup Database', style: AppTypography.titleMedium),
                const SizedBox(height: 4),
                Text('Save a copy of your SQLite database file.',
                    style: AppTypography.bodySmall),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                    label: 'Create Backup',
                    icon: Icons.download,
                    variant: AppButtonVariant.secondary,
                    onPressed: _backupDatabase),
              ],
            ),
          ),

          // ── DEVELOPER TOOLS ──
          const SizedBox(height: AppSpacing.xl),
          Text('Developer Tools', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Generate Test Data', style: AppTypography.titleMedium),
                const SizedBox(height: 4),
                Text(
                    'Populate database with 100 products, 10 employees, and 1000 sales.',
                    style: AppTypography.bodySmall),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    AppButton(
                        label: 'Seed Data',
                        icon: Icons.developer_mode,
                        onPressed: _seedDatabase),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                        label: 'Wipe Data',
                        icon: Icons.delete_forever,
                        variant: AppButtonVariant.danger,
                        onPressed: _wipeDatabase),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
