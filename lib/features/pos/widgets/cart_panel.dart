import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_input.dart';
import '../../../core/database/app_database.dart';
import '../../customers/customer_providers.dart';
import '../pos_controller.dart';
import 'payment_dialog.dart';
import '../../settings/settings_providers.dart';

class CartPanel extends ConsumerWidget {
  const CartPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(posControllerProvider);
    final isEmpty = cart.items.isEmpty;
    final currency = ref.watch(currencyProvider);
    final customersAsync = ref.watch(customersProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        return Container(
          width: isMobile ? double.infinity : 380,
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            border: isMobile
                ? null
                : Border(
                    left: BorderSide(
                      color: Theme.of(context).dividerTheme.color ??
                          AppColors.border,
                    ),
                  ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(Icons.shopping_cart_outlined, size: 20),
                    const SizedBox(width: AppSpacing.xs),
                    Text('Current Sale', style: AppTypography.titleMedium),
                    const Spacer(),
                    // Close button for mobile bottom sheet
                    if (isMobile)
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Customer Selector
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .scaffoldBackgroundColor
                      .withValues(alpha: 0.5),
                  border:
                      const Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_outline,
                        size: 20, color: AppColors.textSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: customersAsync.when(
                        loading: () => const Text('Loading customers...'),
                        error: (e, _) => Text('Error: $e',
                            style: const TextStyle(color: AppColors.danger)),
                        data: (customers) {
                          return DropdownButtonHideUnderline(
                            child: DropdownButton<Customer?>(
                              isExpanded: true,
                              value: cart.selectedCustomer,
                              hint: const Text('Walk-in Customer'),
                              items: [
                                const DropdownMenuItem<Customer?>(
                                  value: null,
                                  child: Text('Walk-in Customer'),
                                ),
                                ...customers.map((c) {
                                  return DropdownMenuItem<Customer?>(
                                    value: c,
                                    child: Text(c.name),
                                  );
                                }),
                              ],
                              onChanged: (customer) {
                                ref
                                    .read(posControllerProvider.notifier)
                                    .setCustomer(customer);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Cart Items
              Expanded(
                child: isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shopping_cart_outlined,
                                size: 48,
                                color: AppColors.textSecondary
                                    .withValues(alpha: 0.5)),
                            const SizedBox(height: AppSpacing.sm),
                            Text('Cart is empty',
                                style: AppTypography.bodySmall),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        itemCount: cart.items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final item = cart.items[i];
                          return Dismissible(
                            key: ValueKey(item.product.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.md),
                              color: AppColors.danger,
                              child:
                                  const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) {
                              ref
                                  .read(posControllerProvider.notifier)
                                  .removeProduct(item.product);
                            },
                            child: ListTile(
                              dense: true,
                              contentPadding:
                                  const EdgeInsets.only(left: 8, right: 0),
                              title: Text(item.product.name,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                  '$currency${item.product.sellingPrice.toStringAsFixed(2)} × ${item.quantity}',
                                  style: AppTypography.bodySmall),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                        Icons.remove_circle_outline,
                                        size: 18),
                                    onPressed: () => ref
                                        .read(posControllerProvider.notifier)
                                        .updateQuantity(
                                            item.product, item.quantity - 1),
                                  ),
                                  InkWell(
                                    onTap: () =>
                                        _showQuantityDialog(context, ref, item),
                                    borderRadius: BorderRadius.circular(4),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        border:
                                            Border.all(color: AppColors.border),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text('${item.quantity}',
                                          style: AppTypography.labelLarge
                                              .copyWith(
                                                  fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline,
                                        size: 18),
                                    onPressed: () {
                                      if (item.quantity >=
                                          item.product.stockQuantity) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                'Only ${item.product.stockQuantity} in stock!'),
                                            backgroundColor: AppColors.danger,
                                          ),
                                        );
                                        return;
                                      }
                                      ref
                                          .read(posControllerProvider.notifier)
                                          .updateQuantity(
                                              item.product, item.quantity + 1);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: AppColors.danger),
                                    tooltip: 'Remove Item',
                                    onPressed: () {
                                      ref
                                          .read(posControllerProvider.notifier)
                                          .removeProduct(item.product);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const Divider(height: 1),

              // Totals Section
              Padding(
                padding: EdgeInsets.only(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  top: AppSpacing.md,
                  bottom: isMobile
                      ? MediaQuery.of(context).padding.bottom + AppSpacing.md
                      : AppSpacing.md,
                ),
                child: Column(
                  children: [
                    _row('Subtotal', cart.subtotal, currency),

                    // DISCOUNT BUTTON ROW
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Discount', style: AppTypography.bodySmall),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(50, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: isEmpty
                              ? null
                              : () => _showDiscountDialog(context, ref,
                                  cart.discountValue, cart.isPercentage),
                          icon: Icon(
                            cart.discountValue > 0 ? Icons.edit : Icons.add,
                            size: 16,
                            color: cart.discountValue > 0
                                ? AppColors.danger
                                : AppColors.primary,
                          ),
                          label: Text(
                            cart.discountValue > 0
                                ? '-$currency${cart.calculatedDiscount.toStringAsFixed(2)} ${cart.isPercentage ? '(${cart.discountValue}%)' : ''}'
                                : 'Add',
                            style: TextStyle(
                              color: cart.discountValue > 0
                                  ? AppColors.danger
                                  : AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (cart.taxAmount > 0)
                      _row('Tax', cart.taxAmount, currency),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total', style: AppTypography.titleMedium),
                        Text('$currency${cart.total.toStringAsFixed(2)}',
                            style: AppTypography.numberMedium),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // CLEAR ALL & CHARGE BUTTONS
                    Row(
                      children: [
                        if (!isEmpty)
                          Padding(
                            padding:
                                const EdgeInsets.only(right: AppSpacing.sm),
                            child: SizedBox(
                              height: 48,
                              width: 48,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  foregroundColor: AppColors.danger,
                                  side:
                                      const BorderSide(color: AppColors.danger),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                onPressed: () => _confirmClear(context, ref),
                                child: const Icon(Icons.delete_sweep),
                              ),
                            ),
                          ),
                        Expanded(
                          child: AppButton(
                            label:
                                'Charge  •  $currency${cart.total.toStringAsFixed(2)}',
                            icon: Icons.point_of_sale,
                            expand: true,
                            onPressed: isEmpty
                                ? null
                                : () => _openPaymentDialog(context, ref, cart),
                          ),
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
    );
  }

  Widget _row(String label, double value, String currency) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.bodySmall),
            Text(
              value < 0
                  ? '-$currency${value.abs().toStringAsFixed(2)}'
                  : '$currency${value.toStringAsFixed(2)}',
              style: AppTypography.bodyMedium,
            ),
          ],
        ),
      );

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Cart?'),
        content: const Text('Are you sure you want to remove all items?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Clear', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      ref.read(posControllerProvider.notifier).clearCart();
    }
  }

  Future<void> _showQuantityDialog(
      BuildContext context, WidgetRef ref, CartItem item) async {
    final ctrl = TextEditingController(text: item.quantity.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter Quantity'),
        content: AppInput(
          label: 'Quantity for ${item.product.name}',
          controller: ctrl,
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text) ?? item.quantity;
              if (val > item.product.stockQuantity) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text('Only ${item.product.stockQuantity} in stock!'),
                    backgroundColor: AppColors.danger,
                  ),
                );
                return;
              }
              Navigator.pop(ctx, val);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (result != null && result > 0) {
      ref
          .read(posControllerProvider.notifier)
          .updateQuantity(item.product, result);
    }
  }

  Future<void> _showDiscountDialog(BuildContext context, WidgetRef ref,
      double currentValue, bool currentIsPct) async {
    final ctrl = TextEditingController(
        text: currentValue > 0 ? currentValue.toStringAsFixed(2) : '');
    bool isPercentage = currentIsPct;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Apply Discount'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Flat')),
                    ButtonSegment(value: true, label: Text('%')),
                  ],
                  selected: {isPercentage},
                  onSelectionChanged: (set) {
                    setState(() => isPercentage = set.first);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppInput(
                  label:
                      isPercentage ? 'Discount Percentage' : 'Discount Amount',
                  controller: ctrl,
                  hint: isPercentage ? 'e.g. 15' : 'e.g. 50',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              if (currentValue > 0)
                TextButton(
                  onPressed: () =>
                      Navigator.pop(ctx, {'value': 0.0, 'isPct': false}),
                  child: const Text('Remove',
                      style: TextStyle(color: AppColors.danger)),
                ),
              ElevatedButton(
                onPressed: () {
                  final val = double.tryParse(ctrl.text) ?? 0.0;
                  Navigator.pop(ctx, {'value': val, 'isPct': isPercentage});
                },
                child: const Text('Apply'),
              ),
            ],
          );
        });
      },
    );

    if (result != null) {
      ref
          .read(posControllerProvider.notifier)
          .applyDiscount(result['value'], result['isPct']);
    }
  }

  Future<void> _openPaymentDialog(
      BuildContext context, WidgetRef ref, CartState cart) async {
    final result = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaymentDialog(total: cart.total),
    );

    if (result == null) return;

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sale #$result completed successfully.'),
        backgroundColor: AppColors.success,
      ),
    );
  }
}
