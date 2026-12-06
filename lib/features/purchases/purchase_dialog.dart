import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';
import '../products/product_providers.dart';
import '../suppliers/supplier_providers.dart';
import 'purchase_service.dart';

// Local helper class (no database id required)
class _CartItem {
  final int productId;
  final int quantity;
  final double unitCost;
  _CartItem({
    required this.productId,
    required this.quantity,
    required this.unitCost,
  });
}

class PurchaseDialog extends ConsumerStatefulWidget {
  const PurchaseDialog({super.key});

  @override
  ConsumerState<PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends ConsumerState<PurchaseDialog> {
  Supplier? _selectedSupplier;
  Product? _selectedProduct;
  final _qtyCtrl = TextEditingController(text: '1');
  final _costCtrl = TextEditingController();

  final List<_CartItem> _cart = [];

  bool _isSaving = false;
  String? _error;

  void _addItem() {
    if (_selectedProduct == null) {
      setState(() => _error = 'Please select a product.');
      return;
    }
    final qty = int.tryParse(_qtyCtrl.text) ?? 0;
    final cost = double.tryParse(_costCtrl.text) ?? 0;

    if (qty <= 0 || cost <= 0) {
      setState(() => _error = 'Quantity and cost must be greater than 0.');
      return;
    }

    setState(() {
      _cart.add(_CartItem(
        productId: _selectedProduct!.id,
        quantity: qty,
        unitCost: cost,
      ));
      _selectedProduct = null;
      _qtyCtrl.text = '1';
      _costCtrl.text = '';
      _error = null;
    });
  }

  double get _totalAmount =>
      _cart.fold(0, (sum, item) => sum + (item.quantity * item.unitCost));

  Future<void> _save() async {
    if (_selectedSupplier == null || _cart.isEmpty) {
      setState(
          () => _error = 'Please select a supplier and add at least one item.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      // Convert to Drift's PurchaseItem
      final items = _cart
          .map((c) => PurchaseItem(
                id: 0,
                purchaseId: 0,
                productId: c.productId,
                quantity: c.quantity,
                unitCost: c.unitCost,
                totalCost: c.quantity * c.unitCost,
              ))
          .toList();

      await ref.read(purchaseServiceProvider).addPurchase(
            supplierId: _selectedSupplier!.id,
            items: items,
            totalAmount: _totalAmount,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(suppliersProvider);
    final productsAsync = ref.watch(productsProvider);

    return Dialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('New Purchase Order',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.md),
              suppliersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error: $e'),
                data: (suppliers) => DropdownButtonFormField<Supplier>(
                  initialValue: _selectedSupplier,
                  decoration: const InputDecoration(
                      labelText: 'Select Supplier',
                      border: OutlineInputBorder()),
                  items: suppliers
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSupplier = v),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              productsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error: $e'),
                data: (products) => Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<Product>(
                        initialValue: _selectedProduct,
                        decoration: const InputDecoration(
                            labelText: 'Product', border: OutlineInputBorder()),
                        items: products
                            .map((p) =>
                                DropdownMenuItem(value: p, child: Text(p.name)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedProduct = v),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 1,
                      child: AppInput(
                        label: 'Qty',
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: AppInput(
                        label: 'Cost per Unit',
                        controller: _costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filled(
                      icon: const Icon(Icons.add),
                      onPressed: _addItem,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              SizedBox(
                height: 150,
                child: _cart.isEmpty
                    ? const Center(child: Text('No items added yet.'))
                    : ListView.builder(
                        itemCount: _cart.length,
                        itemBuilder: (context, i) {
                          final item = _cart[i];
                          final prodName = productsAsync.maybeWhen(
                            data: (list) => list
                                .firstWhere((p) => p.id == item.productId)
                                .name,
                            orElse: () => 'Unknown',
                          );
                          return ListTile(
                            dense: true,
                            title: Text(prodName),
                            subtitle: Text(
                                '${item.quantity} units x ${item.unitCost}'),
                            trailing: Text(
                                'Total: ${(item.quantity * item.unitCost).toStringAsFixed(2)}'),
                          );
                        },
                      ),
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Amount:',
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    _totalAmount.toStringAsFixed(2),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: AppColors.success),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.ghost,
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppButton(
                    label: _isSaving ? 'Saving...' : 'Save Purchase',
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _save,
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
