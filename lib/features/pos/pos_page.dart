import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/widgets/app_input.dart';
import 'pos_controller.dart';
import 'widgets/barcode_scanner_page.dart';
import 'widgets/cart_panel.dart';
import 'widgets/product_grid.dart';

class PosPage extends ConsumerWidget {
  const PosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItemCount =
        ref.watch(posControllerProvider.select((s) => s.items.length));

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.enter) {
          final barcode = ref.read(posSearchQueryProvider).trim();

          if (barcode.isNotEmpty) {
            Future.microtask(() async {
              final success = await ref
                  .read(posControllerProvider.notifier)
                  .addProductByBarcode(barcode);

              if (success) {
                ref.read(posSearchQueryProvider.notifier).state = '';
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Product not found!'),
                        backgroundColor: AppColors.danger),
                  );
                }
              }
            });
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 800;

          if (isMobile) {
            return Stack(
              children: [
                Column(
                  children: [
                    _buildSearchBar(context, ref, isMobile: true),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 70.0),
                        child: ProductGrid(),
                      ),
                    ),
                  ],
                ),
                // Floating Cart Button for Mobile
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: FloatingActionButton.extended(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        // FIXED: Solid background instead of transparent
                        backgroundColor: Theme.of(context).cardTheme.color,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) => SizedBox(
                          height: MediaQuery.of(context).size.height * 0.85,
                          child: const CartPanel(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.shopping_cart),
                    label: Text('Cart ($cartItemCount)'),
                  ),
                ),
              ],
            );
          }

          // --- DESKTOP LAYOUT ---
          return Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _buildSearchBar(context, ref, isMobile: false),
                    const Expanded(child: ProductGrid()),
                  ],
                ),
              ),
              Container(
                width: 380,
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: Theme.of(context).dividerTheme.color ??
                          AppColors.border,
                    ),
                  ),
                ),
                child: const CartPanel(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, WidgetRef ref,
      {required bool isMobile}) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: AppInput(
              hint: 'Search products or scan barcode...',
              prefix: const Icon(Icons.search, size: 20),
              onChanged: (value) {
                ref.read(posSearchQueryProvider.notifier).state = value;
              },
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: IconButton(
              icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary),
              tooltip: 'Scan with Camera',
              onPressed: () async {
                final code = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
                );
                if (code != null) {
                  final success = await ref
                      .read(posControllerProvider.notifier)
                      .addProductByBarcode(code);
                  if (!success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Product not found!'),
                          backgroundColor: AppColors.danger),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
