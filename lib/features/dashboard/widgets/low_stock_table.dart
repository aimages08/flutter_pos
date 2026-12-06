import 'package:flutter/material.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_badge.dart';

class LowStockTable extends StatelessWidget {
  final List<Product> products;

  const LowStockTable({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Low Stock Alerts',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Divider(height: 1),
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Text('All products are well stocked!',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final product = products[index];
                return ListTile(
                  title: Text(product.name),
                  subtitle: Text('SKU: ${product.sku ?? "N/A"}'),
                  trailing: StatusBadge(
                    label: '${product.stockQuantity} Left',
                    tone: product.stockQuantity == 0
                        ? StatusTone.danger
                        : StatusTone.warning,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
