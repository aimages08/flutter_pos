import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/section_header.dart';
import '../products/product_providers.dart'; // for categoriesProvider
import 'category_dialog.dart';
import 'category_service.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Categories',
            subtitle: 'Organize products into categories for faster checkout.',
            trailing: AppButton(
              label: 'New Category',
              icon: Icons.add,
              onPressed: () => _openCategoryDialog(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          categoriesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppColors.danger)),
            data: (list) {
              if (list.isEmpty) {
                return const AppCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child:
                          Text('No categories yet. Add your first one above.'),
                    ),
                  ),
                );
              }
              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final c in list)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: AppColors.border, width: 0.5)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(c.name,
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, size: 20),
                              tooltip: 'Edit',
                              onPressed: () => _openCategoryDialog(context, ref,
                                  category: c),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 20, color: AppColors.danger),
                              tooltip: 'Delete',
                              onPressed: () => _confirmDelete(context, ref, c),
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

  Future<void> _openCategoryDialog(BuildContext context, WidgetRef ref,
      {dynamic category}) async {
    final didSave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CategoryDialog(category: category),
    );

    if (didSave == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(category == null ? 'Category added!' : 'Category updated!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, dynamic category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category?'),
        content: Text(
            'Are you sure you want to delete "${category.name}"? Products in this category will become uncategorized.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(categoryServiceProvider).deleteCategory(category.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category deleted.')),
        );
      }
    }
  }
}
