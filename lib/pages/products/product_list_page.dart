import 'package:flutter/material.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/category_model.dart';
import 'package:packman_kot_app/model/product_model.dart';
import 'package:packman_kot_app/providers/cart_provider.dart';
import 'package:packman_kot_app/providers/product_provider.dart';
import 'package:packman_kot_app/widgets/app_bar_widget.dart';
import 'package:packman_kot_app/widgets/cached_image_widget.dart';
import 'package:packman_kot_app/widgets/cart_bottom_bar.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({
    super.key,
    required this.category,
    this.orderTypeId = DEFAULT_ORDER_TYPE_ID,
  });

  final MenuCategory category;
  final int orderTypeId;

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts(
            categoryId: widget.category.categoryId,
            subCategoryId: widget.category.subCategoryId,
            orderTypeId: widget.orderTypeId,
          );
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final threshold = _scrollController.position.maxScrollExtent - 180;
    if (_scrollController.position.pixels >= threshold) {
      context.read<ProductProvider>().loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showItemNoteDialog(ProductModel product) async {
    final cart = context.read<CartProvider>();
    final existingNote = cart.itemForProduct(product.productId)?.note ?? '';
    final controller = TextEditingController(text: existingNote);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Kitchen Note • ${product.productName}'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Less spicy, extra sauce, no onions...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save Note'),
          ),
        ],
      ),
    );

    if (result != null && mounted) {
      cart.updateItemNote(product.productId, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: widget.category.categoryName,
        subtitle: widget.category.arabicName.isNotEmpty
            ? widget.category.arabicName
            : 'Category #${widget.category.categoryId}',
        showBack: true,
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              // Search + Pagination Status Header
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: provider.setSearchQuery,
                      decoration: InputDecoration(
                        hintText:
                            'Search in ${widget.category.categoryName}...',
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
                    if (!provider.loading && provider.totalFilteredCount > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            'Showing ${provider.visibleProducts.length} of ${provider.totalFilteredCount} items',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Page ${provider.currentPage} / ${provider.totalPages}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildBody(ProductProvider provider) {
    if (provider.loading) {
      return _buildLoadingSkeleton();
    }

    if (provider.errorMessage != null && provider.visibleProducts.isEmpty) {
      return _buildErrorState(provider);
    }

    if (provider.visibleProducts.isEmpty) {
      return _buildEmptyState(provider);
    }

    final products = provider.visibleProducts;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: provider.refresh,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        itemCount: products.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == products.length) {
            return _buildPaginationFooter(provider);
          }
          final product = products[index];
          return _ProductCard(
            product: product,
            onEditNote: () => _showItemNoteDialog(product),
          );
        },
      ),
    );
  }

  Widget _buildPaginationFooter(ProductProvider provider) {
    if (provider.loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Loading next page...',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    if (provider.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Center(
          child: OutlinedButton.icon(
            onPressed: provider.loadNextPage,
            icon: const Icon(Icons.expand_more_rounded),
            label: Text(
              'Load More (${provider.totalFilteredCount - provider.visibleProducts.length} remaining)',
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(
          'All ${provider.totalFilteredCount} items loaded',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFEDE6DC),
      highlightColor: const Color(0xFFF8F4EE),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          height: 106,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ProductProvider provider) {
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
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 36,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Could Not Load Products',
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
              onPressed: provider.refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ProductProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.no_meals_rounded,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              provider.searchQuery.isNotEmpty
                  ? 'No items match "${provider.searchQuery}"'
                  : 'No products in ${widget.category.categoryName}',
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
                onPressed: provider.refresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onEditNote,
  });

  final ProductModel product;
  final VoidCallback onEditNote;

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        final qty = cart.quantityForProduct(product.productId);
        final cartItem = cart.itemForProduct(product.productId);
        final accent = AppUtils.parseColorCode(
          product.colorCode,
          fallback: AppColors.primary,
        );

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CachedImageWidget(
                  imageUrl: product.imageUrl,
                  screenHeight: 82,
                  screenWidth: 82,
                  borderRadius: BorderRadius.circular(12),
                  fallbackBackgroundColor: accent.withValues(alpha: 0.12),
                  fallbackIconColor: accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              product.productName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 15),
                            ),
                          ),
                          if (product.isLocked)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Locked',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (product.arabicName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          product.arabicName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              'VAT ${product.vatValue.toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (product.hasActivePromo)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'PROMO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                          if (cartItem != null && cartItem.note.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Note: ${cartItem.note}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppUtils.formatCurrency(
                                product.effectivePrice,
                                symbol: cart.currencySymbol,
                                decimals: cart.decimalPart,
                              ),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          if (qty > 0) ...[
                            IconButton(
                              tooltip: 'Kitchen Note',
                              visualDensity: VisualDensity.compact,
                              onPressed: onEditNote,
                              icon: Icon(
                                (cartItem?.note.isNotEmpty ?? false)
                                    ? Icons.sticky_note_2_rounded
                                    : Icons.sticky_note_2_outlined,
                                color: AppColors.secondary,
                                size: 20,
                              ),
                            ),
                            _QuantityStepper(
                              qty: qty,
                              onDecrement: () =>
                                  cart.decrementProduct(product.productId),
                              onIncrement: () => cart.incrementProduct(product),
                            ),
                          ] else
                            SizedBox(
                              height: 36,
                              child: ElevatedButton.icon(
                                onPressed: product.isLocked
                                    ? null
                                    : () => cart.addProduct(product),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(86, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 17),
                                label: const Text(
                                  'Add',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.qty,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(10),
            ),
            onTap: onDecrement,
            child: const SizedBox(
              width: 34,
              height: 36,
              child: Icon(
                Icons.remove_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$qty',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(10),
            ),
            onTap: onIncrement,
            child: const SizedBox(
              width: 34,
              height: 36,
              child: Icon(
                Icons.add_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
