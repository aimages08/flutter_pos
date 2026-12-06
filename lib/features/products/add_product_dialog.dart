import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_input.dart';
import 'product_providers.dart';
import 'product_service.dart';

class ProductDialog extends ConsumerStatefulWidget {
  final Product? productToEdit; // If null, it's Add. If not, it's Edit.
  const ProductDialog({super.key, this.productToEdit});

  @override
  ConsumerState<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends ConsumerState<ProductDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _purchaseCtrl;
  late final TextEditingController _sellingCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _minStockCtrl;
  late final TextEditingController _taxCtrl;

  int? _categoryId;
  String _uom = 'Piece';
  DateTime? _expiryDate;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;

    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _purchaseCtrl = TextEditingController(
        text: p?.purchasePrice.toStringAsFixed(2) ?? '0.00');
    _sellingCtrl = TextEditingController(
        text: p?.sellingPrice.toStringAsFixed(2) ?? '0.00');
    _stockCtrl =
        TextEditingController(text: p?.stockQuantity.toString() ?? '0');
    _minStockCtrl =
        TextEditingController(text: p?.minStockAlert.toString() ?? '5');
    _taxCtrl = TextEditingController(text: p?.taxRate.toString() ?? '0.0');

    _categoryId = p?.categoryId;
    _uom = p?.unitOfMeasure ?? 'Piece';
    _expiryDate = p?.expiryDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _barcodeCtrl.dispose();
    _purchaseCtrl.dispose();
    _sellingCtrl.dispose();
    _stockCtrl.dispose();
    _minStockCtrl.dispose();
    _taxCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Product name is required.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final service = ref.read(productServiceProvider);

      if (widget.productToEdit == null) {
        // ADD NEW
        await service.addProduct(
          name: _nameCtrl.text.trim(),
          sku: _skuCtrl.text.trim().isEmpty ? null : _skuCtrl.text.trim(),
          barcode: _barcodeCtrl.text.trim().isEmpty
              ? null
              : _barcodeCtrl.text.trim(),
          categoryId: _categoryId,
          purchasePrice: double.tryParse(_purchaseCtrl.text) ?? 0,
          sellingPrice: double.tryParse(_sellingCtrl.text) ?? 0,
          stockQuantity: int.tryParse(_stockCtrl.text) ?? 0,
          minStockAlert: int.tryParse(_minStockCtrl.text) ?? 5,
          unitOfMeasure: _uom,
          taxRate: double.tryParse(_taxCtrl.text) ?? 0.0,
          expiryDate: _expiryDate,
        );
      } else {
        // EDIT EXISTING
        await service.updateProduct(
          id: widget.productToEdit!.id,
          name: _nameCtrl.text.trim(),
          sku: _skuCtrl.text.trim().isEmpty ? null : _skuCtrl.text.trim(),
          barcode: _barcodeCtrl.text.trim().isEmpty
              ? null
              : _barcodeCtrl.text.trim(),
          categoryId: _categoryId,
          purchasePrice: double.tryParse(_purchaseCtrl.text) ?? 0,
          sellingPrice: double.tryParse(_sellingCtrl.text) ?? 0,
          stockQuantity: int.tryParse(_stockCtrl.text) ?? 0,
          minStockAlert: int.tryParse(_minStockCtrl.text) ?? 5,
          unitOfMeasure: _uom,
          taxRate: double.tryParse(_taxCtrl.text) ?? 0.0,
          expiryDate: _expiryDate,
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
    final categoriesAsync = ref.watch(categoriesProvider);

    final purchase = double.tryParse(_purchaseCtrl.text) ?? 0;
    final selling = double.tryParse(_sellingCtrl.text) ?? 0;
    final profit = selling - purchase;
    final marginPercent = purchase > 0 ? (profit / purchase) * 100 : 0.0;
    final isEditing = widget.productToEdit != null;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEditing ? 'Edit Product' : 'Add New Product',
                  style: AppTypography.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppInput(
                          label: 'Product Name *', controller: _nameCtrl),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppInput(
                          label: 'Barcode (EAN/UPC)', controller: _barcodeCtrl),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppInput(
                          label: 'SKU (Optional)', controller: _skuCtrl),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: categoriesAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Error: $e'),
                        data: (cats) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Category', style: AppTypography.labelMedium),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              initialValue: _categoryId,
                              decoration: const InputDecoration(
                                  hintText: 'Select category'),
                              items: cats
                                  .map((c) => DropdownMenuItem(
                                      value: c.id, child: Text(c.name)))
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _categoryId = val),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Unit of Measure',
                              style: AppTypography.labelMedium),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _uom,
                            items: ['Piece', 'Kg', 'Gram', 'Liter', 'Box']
                                .map((u) =>
                                    DropdownMenuItem(value: u, child: Text(u)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _uom = val);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppInput(
                        label: 'Tax Rate (%)',
                        controller: _taxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppInput(
                        label: 'Purchase Price',
                        controller: _purchaseCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppInput(
                        label: 'Selling Price',
                        controller: _sellingCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                if (purchase > 0) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Profit: \$${profit.toStringAsFixed(2)} (${marginPercent.toStringAsFixed(1)}% margin)',
                    style: TextStyle(
                      color: profit < 0 ? AppColors.danger : AppColors.success,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppInput(
                        label: 'Stock Quantity',
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppInput(
                        label: 'Low Stock Alert (Min Qty)',
                        controller: _minStockCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Expiry Date (Optional)',
                        style: AppTypography.labelMedium),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.sm + 2),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _expiryDate == null
                                  ? 'Select date'
                                  : '${_expiryDate!.year}-${_expiryDate!.month.toString().padLeft(2, '0')}-${_expiryDate!.day.toString().padLeft(2, '0')}',
                              style: AppTypography.bodyMedium.copyWith(
                                color: _expiryDate == null
                                    ? AppColors.textSecondary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const Icon(Icons.calendar_today, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(_error!,
                      style: const TextStyle(
                          color: AppColors.danger, fontSize: 13)),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.ghost,
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: _saving
                            ? 'Saving...'
                            : (isEditing ? 'Save Changes' : 'Save Product'),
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
      ),
    );
  }
}
