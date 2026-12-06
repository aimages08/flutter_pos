import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/permissions.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../../settings/settings_providers.dart';
import '../pos_controller.dart';
import '../print_service.dart';

class PaymentDialog extends ConsumerStatefulWidget {
  final double total;
  const PaymentDialog({super.key, required this.total});

  @override
  ConsumerState<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<PaymentDialog> {
  String _paymentMethod = 'Cash';
  bool _isProcessing = false;

  Future<void> _processPayment() async {
    try {
      requirePermission(ref, Perm.pos);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red),
        );
      }
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final cart = ref.read(posControllerProvider);
      final db = ref.read(databaseProvider);
      final user = ref.read(authProvider);
      final printBehavior =
          ref.read(printBehaviorProvider); // 0=Never, 1=Ask, 2=Always

      if (user == null) throw Exception('No logged-in user found.');
      if (_paymentMethod == 'Credit' && cart.selectedCustomer == null) {
        throw Exception('Please select a customer for Credit sales.');
      }

      final items = cart.items.map((item) {
        return SaleItemsCompanion.insert(
          saleId: 0,
          productId: item.product.id,
          quantity: item.quantity,
          unitPrice: item.product.sellingPrice,
          totalPrice: item.totalPrice,
          purchasePriceSnapshot: Value(item.product.purchasePrice),
        );
      }).toList();

      // 1. Save the sale
      final saleId = await db.completeSale(
        items: items,
        total: cart.total,
        paymentMethod: _paymentMethod,
        userId: user.id,
        customerId: cart.selectedCustomer?.id,
      );

      // 2. Handle Printing based on Settings
      if (printBehavior == 2) {
        // ALWAYS PRINT
        await _printReceipt(saleId, cart);
      } else if (printBehavior == 1) {
        // ASK EVERY TIME
        if (mounted) {
          final shouldPrint = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: const Text('Sale Complete!'),
              content: const Text('Do you want to print a receipt?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('No, Skip'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Yes, Print'),
                ),
              ],
            ),
          );

          if (shouldPrint == true) {
            await _printReceipt(saleId, cart);
          }
        }
      }
      // If printBehavior == 0 (NEVER), we just skip this block.

      // 3. Clear cart and close
      ref.read(posControllerProvider.notifier).clearCart();
      if (mounted) Navigator.of(context).pop(saleId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _printReceipt(int saleId, CartState cart) async {
    try {
      final db = ref.read(databaseProvider);
      final sale = await (db.select(db.sales)
            ..where((s) => s.id.equals(saleId)))
          .getSingle();

      final printService = PrintService();
      final printers = await printService.getPrinters();

      if (printers.isNotEmpty) {
        await printService.connect(printers.first);
        await printService.printReceipt(
          storeName: ref.read(storeNameProvider),
          invoiceNumber: sale.invoiceNumber,
          items: cart.items
              .map((e) => {
                    'name': e.product.name,
                    'qty': e.quantity,
                    'price': e.product.sellingPrice.toStringAsFixed(2),
                    'total': e.totalPrice.toStringAsFixed(2),
                  })
              .toList(),
          total: cart.total,
          discount: cart.calculatedDiscount,
          tax: cart.taxAmount,
          paymentMethod: _paymentMethod,
          currency: ref.read(currencyProvider),
          printer: printers.first,
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sale saved, but no printer found.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (printError) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sale saved, but printing failed: $printError'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(currencyProvider);

    return AlertDialog(
      title: Text('Checkout - $currency${widget.total.toStringAsFixed(2)}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Select Payment Method'),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                  value: 'Cash', label: Text('Cash'), icon: Icon(Icons.money)),
              ButtonSegment(
                  value: 'Card',
                  label: Text('Card'),
                  icon: Icon(Icons.credit_card)),
              ButtonSegment(
                  value: 'Credit',
                  label: Text('Credit'),
                  icon: Icon(Icons.account_balance_wallet)),
            ],
            selected: {_paymentMethod},
            onSelectionChanged: (set) =>
                setState(() => _paymentMethod = set.first),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isProcessing ? null : _processPayment,
          child: _isProcessing
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Complete Sale'),
        ),
      ],
    );
  }
}
