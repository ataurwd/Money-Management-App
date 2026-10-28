import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/providers.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/icon_helper.dart';
import '../../../data/models/category_model.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<String> availableIcons = [
    'restaurant',
    'directions_car',
    'shopping_bag',
    'receipt_long',
    'home',
    'medical_services',
    'school',
    'movie',
    'flight',
    'people',
    'face',
    'payments',
    'laptop_mac',
    'store',
    'trending_up',
    'card_giftcard',
    'local_grocery_store',
    'fitness_center',
    'pets',
    'savings',
  ];

  static const List<String> availableColors = [
    '#EF4444',
    '#F97316',
    '#F59E0B',
    '#10B981',
    '#0D9488',
    '#0EA5E9',
    '#3B82F6',
    '#6366F1',
    '#8B5CF6',
    '#EC4899',
    '#64748B',
    '#854D0E',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _addOrEditCategory({CategoryModel? existing, required String type}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    String selectedIcon = existing?.iconName ?? availableIcons.first;
    String selectedColor = existing?.colorHex ?? availableColors.first;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Add Category' : 'Edit Category'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Category Name *',
                        hintText: 'e.g. Groceries, Gym...',
                      ),
                      autofocus: true,
                    ),
                    const SizedBox(height: 16),
                    const Text('Select Icon', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableIcons.map((ic) {
                        final isSelected = selectedIcon == ic;
                        return InkWell(
                          onTap: () {
                            setDialogState(() {
                              selectedIcon = ic;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
                                  : null,
                              border: Border.all(
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.grey.withValues(alpha: 0.3),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              IconHelper.getIcon(ic),
                              size: 20,
                              color: isSelected ? Theme.of(context).colorScheme.primary : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text('Select Color', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableColors.map((hex) {
                        final color = IconHelper.parseColor(hex);
                        final isSelected = selectedColor == hex;
                        return InkWell(
                          onTap: () {
                            setDialogState(() {
                              selectedColor = hex;
                            });
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.transparent,
                                width: 2,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.3),
                                        blurRadius: 4,
                                        spreadRadius: 1,
                                      )
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check, size: 16, color: Colors.white)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.trim().isNotEmpty) {
                      Navigator.of(ctx).pop(true);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && nameController.text.trim().isNotEmpty) {
      final repo = ref.read(categoryRepositoryProvider);
      if (existing != null) {
        final updated = existing.copyWith(
          name: nameController.text.trim(),
          iconName: selectedIcon,
          colorHex: selectedColor,
        );
        await repo.updateCategory(updated);
      } else {
        final newCategory = CategoryModel(
          id: const Uuid().v4(),
          name: nameController.text.trim(),
          type: type,
          iconName: selectedIcon,
          colorHex: selectedColor,
          isDefault: false,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        );
        await repo.insertCategory(newCategory);
      }
      ref.invalidate(categoriesProvider(type));
    }
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final repo = ref.read(categoryRepositoryProvider);
    final count = await repo.getTransactionCountForCategory(category.id);
    if (!mounted) return;

    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Category',
      message: count > 0
          ? '${category.name} is used in $count historical transaction${count == 1 ? '' : 's'}. Deleting it will keep the transactions but clear their category tag. Continue?'
          : 'Are you sure you want to delete ${category.name}?',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (confirmed) {
      await repo.deleteCategory(category.id);
      ref.invalidate(categoriesProvider(category.type));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Categories'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Expense Categories'),
            Tab(text: 'Income Categories'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCategoryList('expense'),
          _buildCategoryList('income'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final currentType = _tabController.index == 0 ? 'expense' : 'income';
          _addOrEditCategory(type: currentType);
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildCategoryList(String type) {
    final categoriesAsync = ref.watch(categoriesProvider(type));

    return categoriesAsync.when(
      data: (categories) {
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final cat = categories[index];
            final color = IconHelper.parseColor(cat.colorHex);

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    IconHelper.getIcon(cat.iconName),
                    color: color,
                    size: 22,
                  ),
                ),
                title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: cat.isDefault
                    ? const Chip(
                        label: Text('Default', style: TextStyle(fontSize: 10)),
                        padding: EdgeInsets.zero,
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () => _addOrEditCategory(existing: cat, type: type),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => _deleteCategory(cat),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }
}
