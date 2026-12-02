import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:packman_kot_app/app/app_routes.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/category_model.dart';
import 'package:packman_kot_app/providers/auth_provider.dart';
import 'package:packman_kot_app/providers/cart_provider.dart';
import 'package:packman_kot_app/providers/category_provider.dart';
import 'package:packman_kot_app/providers/product_provider.dart';
import 'package:packman_kot_app/widgets/app_bar_widget.dart';
import 'package:packman_kot_app/widgets/cached_image_widget.dart';
import 'package:packman_kot_app/widgets/cart_bottom_bar.dart';
import 'package:packman_kot_app/widgets/kot_receipt_preview_sheet.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class CategoryListPage extends StatefulWidget {
  const CategoryListPage({super.key});

  @override
  State<CategoryListPage> createState() => _CategoryListPageState();
}

class _CategoryListPageState extends State<CategoryListPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().fetchMasterData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Sign Out of POS?'),
        content: const Text(
          'Your active POS session and current cart will be cleared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await context.read<AuthProvider>().logOut();
    if (!mounted) return;
    context.read<CartProvider>().clearCart();
    context.read<CategoryProvider>().reset();
    context.read<ProductProvider>().reset();
    context.go(AppRoutes.LOGIN_PAGE);
  }

  void _openCategoryProducts(MenuCategory category) {
    final orderTypeId = context.read<CategoryProvider>().selectedOrderTypeId;
    context.read<CartProvider>().setOrderTypeId(orderTypeId);
    context.push(
      AppRoutes.PRODUCT_LIST_PAGE,
      extra: {
        'category': category,
        'orderTypeId': orderTypeId,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authSession = context.watch<AuthProvider>().session;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Menu Categories',
        subtitle: authSession != null
            ? '${authSession.userName} • Branch ${authSession.branchId} • Counter ${authSession.counterId}'
            : 'Packman Restaurant KOT',
        extraActions: [
          IconButton(
            tooltip: 'KOT Printer Setup',
            onPressed: () => showPrinterSettingsDialog(context),
            icon: const Icon(
              Icons.print_outlined,
              color: AppColors.textSecondary,
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: _handleLogout,
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      body: Consumer<CategoryProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              // Search & Order Type Filter Header
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: provider.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Search menu categories...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                        ),
                        suffixIcon: provider.searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  provider.setSearchQuery('');
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    if (provider.orderTypes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: provider.orderTypes.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final orderType = provider.orderTypes[index];
                            final selected = orderType.orderTypeId ==
                                provider.selectedOrderTypeId;
                            return ChoiceChip(
                              label: Text(orderType.orderType),
                              selected: selected,
                              avatar: Icon(
                                _orderTypeIcon(orderType.orderTypeId),
                                size: 16,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              onSelected: (_) {
                                provider.selectOrderType(orderType.orderTypeId);
                                context
                                    .read<CartProvider>()
                                    .setOrderTypeId(orderType.orderTypeId);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: _buildBody(provider),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const CartBottomBar(),
    );
  }

  Widget _buildBody(CategoryProvider provider) {
    if (provider.loading && provider.categories.isEmpty) {
      return _buildLoadingSkeleton();
    }

    if (provider.errorMessage != null && provider.categories.isEmpty) {
      return _buildErrorState(provider);
    }

    final categories = provider.filteredCategories;
    if (categories.isEmpty) {
      return _buildEmptyState(provider);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => provider.fetchMasterData(forceRefresh: true),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth >= 900
              ? 4
              : constraints.maxWidth >= 600
                  ? 3
                  : 2;

          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.08,
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final accent = AppUtils.parseColorCode(
                category.colorCode,
                fallback: CATEGORY_ACCENT_PALETTE[
                    index % CATEGORY_ACCENT_PALETTE.length],
              );
              return _CategoryCard(
                category: category,
                accentColor: accent,
                onTap: () => _openCategoryProducts(category),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFEDE6DC),
      highlightColor: const Color(0xFFF8F4EE),
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.08,
        ),
        itemCount: 6,
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(CategoryProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.errorLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.error,
                size: 36,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Unable to Load Categories',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              provider.errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => provider.fetchMasterData(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(CategoryProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              provider.searchQuery.isNotEmpty
                  ? 'No categories match "${provider.searchQuery}"'
                  : 'No categories available',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (provider.searchQuery.isNotEmpty)
              OutlinedButton(
                onPressed: () {
                  _searchController.clear();
                  provider.setSearchQuery('');
                },
                child: const Text('Clear Search'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => provider.fetchMasterData(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reload Categories'),
              ),
          ],
        ),
      ),
    );
  }

  IconData _orderTypeIcon(int orderTypeId) {
    switch (orderTypeId) {
      case 1:
        return Icons.table_restaurant_rounded;
      case 2:
        return Icons.takeout_dining_rounded;
      case 3:
        return Icons.directions_car_rounded;
      case 4:
        return Icons.delivery_dining_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.accentColor,
    required this.onTap,
  });

  final MenuCategory category;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 5,
              color: accentColor,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CachedImageWidget(
                          imageUrl: category.imageUrl,
                          screenHeight: 48,
                          screenWidth: 48,
                          borderRadius: BorderRadius.circular(12),
                          fallbackBackgroundColor:
                              accentColor.withValues(alpha: 0.13),
                          fallbackIconColor: accentColor,
                          fallbackIcon: _categoryIcon(category.categoryName),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '#${category.categoryId}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      category.categoryName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (category.arabicName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        category.arabicName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    const Row(
                      children: [
                        Text(
                          'Browse Menu',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('juice') || lower.contains('drink')) {
      return Icons.local_bar_rounded;
    }
    if (lower.contains('tea') || lower.contains('coffee')) {
      return Icons.local_cafe_rounded;
    }
    if (lower.contains('rice') || lower.contains('biriyani')) {
      return Icons.rice_bowl_rounded;
    }
    if (lower.contains('burger') || lower.contains('fast')) {
      return Icons.lunch_dining_rounded;
    }
    return Icons.restaurant_menu_rounded;
  }
}
