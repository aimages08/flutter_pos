import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import '../settings/settings_providers.dart';
import 'purchase_dialog.dart';
import 'purchase_service.dart';

class PurchasesPage extends ConsumerStatefulWidget {
  const PurchasesPage({super.key});

  @override
  ConsumerState<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends ConsumerState<PurchasesPage> {
  int _currentPage = 0;
  static const int _itemsPerPage = 15;

  @override
  Widget build(BuildContext context) {
    final purchasesAsync = ref.watch(purchasesProvider);
    final currency = ref.watch(currencyProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Purchases',
            subtitle: 'Record inventory received from suppliers.',
            trailing: AppButton(
              label: 'New Purchase',
              icon: Icons.add_shopping_cart,
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const PurchaseDialog(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          purchasesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (allPurchases) {
              if (allPurchases.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Text('No purchases recorded yet.'),
                  ),
                );
              }

              // --- PAGINATION LOGIC ---
              final totalPages = (allPurchases.length / _itemsPerPage).ceil();
              if (_currentPage >= totalPages) {
                _currentPage = totalPages - 1;
              }

              final startIndex = _currentPage * _itemsPerPage;
              final endIndex =
                  (startIndex + _itemsPerPage > allPurchases.length)
                      ? allPurchases.length
                      : startIndex + _itemsPerPage;

              final paginatedPurchases =
                  allPurchases.sublist(startIndex, endIndex);

              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    // List of Purchases
                    for (final p in paginatedPurchases)
                      Container(
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: AppColors.border, width: 0.5)),
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.local_shipping,
                                color: Colors.white, size: 20),
                          ),
                          title: Text(p.referenceNumber,
                              style: AppTypography.titleMedium),
                          subtitle: Text(
                              'Date: ${p.createdAt.toString().substring(0, 16)}',
                              style: AppTypography.bodySmall),
                          trailing: Text(
                            '$currency${p.totalAmount.toStringAsFixed(2)}',
                            style: AppTypography.titleMedium
                                .copyWith(color: AppColors.success),
                          ),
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
                              'Showing ${startIndex + 1}-$endIndex of ${allPurchases.length} purchases',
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
}
