import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/product_model.dart';
import 'package:packman_kot_app/repositories/product_repository.dart';

@lazySingleton
class ProductProvider extends ChangeNotifier {
  ProductProvider(this.productRepository);

  final IProductRepository productRepository;

  bool loading = false;
  bool loadingMore = false;
  String? errorMessage;

  int? activeCategoryId;
  int activeSubCategoryId = DEFAULT_SUB_CATEGORY_ID;
  int activeOrderTypeId = DEFAULT_ORDER_TYPE_ID;

  final int pageSize = DEFAULT_PAGE_SIZE;
  int currentPage = 1;
  String searchQuery = '';

  List<ProductModel> _allProducts = [];
  List<ProductModel> visibleProducts = [];

  List<ProductModel> get _filteredSource {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _allProducts;
    return _allProducts.where((p) {
      return p.productName.toLowerCase().contains(query) ||
          p.arabicName.toLowerCase().contains(query) ||
          p.productId.toString().contains(query);
    }).toList();
  }

  int get totalFilteredCount => _filteredSource.length;

  int get totalPages {
    if (totalFilteredCount == 0) return 1;
    return (totalFilteredCount / pageSize).ceil();
  }

  bool get hasMore => visibleProducts.length < _filteredSource.length;

  Future<void> loadProducts({
    required int categoryId,
    int subCategoryId = DEFAULT_SUB_CATEGORY_ID,
    int orderTypeId = DEFAULT_ORDER_TYPE_ID,
    bool forceRefresh = false,
  }) async {
    final sameContext = activeCategoryId == categoryId &&
        activeSubCategoryId == subCategoryId &&
        activeOrderTypeId == orderTypeId;

    if (!forceRefresh && sameContext && _allProducts.isNotEmpty) {
      return;
    }

    activeCategoryId = categoryId;
    activeSubCategoryId = subCategoryId;
    activeOrderTypeId = orderTypeId;

    if (!sameContext) {
      searchQuery = '';
    }

    try {
      loading = true;
      loadingMore = false;
      errorMessage = null;
      currentPage = 1;
      visibleProducts = [];
      notifyListeners();

      final fetched = await productRepository.fetchProducts(
        categoryId: categoryId,
        subCategoryId: subCategoryId,
        orderTypeId: orderTypeId,
      );

      _allProducts = fetched;
      _applyPaginationSlice(page: 1);
    } catch (err) {
      errorMessage = err.toString().replaceFirst('Exception: ', '');
      _allProducts = [];
      visibleProducts = [];
      debugPrint('ERROR while fetching products ==> $err');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadNextPage() async {
    if (loading || loadingMore || !hasMore) return;

    loadingMore = true;
    notifyListeners();

    // Brief frame yield so the bottom pagination spinner renders smoothly
    await Future<void>.delayed(const Duration(milliseconds: 220));

    currentPage += 1;
    _applyPaginationSlice(page: currentPage);
    loadingMore = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (activeCategoryId == null) return;
    await loadProducts(
      categoryId: activeCategoryId!,
      subCategoryId: activeSubCategoryId,
      orderTypeId: activeOrderTypeId,
      forceRefresh: true,
    );
  }

  void setSearchQuery(String query) {
    if (searchQuery == query) return;
    searchQuery = query;
    currentPage = 1;
    _applyPaginationSlice(page: 1);
    notifyListeners();
  }

  void _applyPaginationSlice({required int page}) {
    final source = _filteredSource;
    final endIndex = (page * pageSize).clamp(0, source.length);
    visibleProducts = source.sublist(0, endIndex);
  }

  void reset() {
    _allProducts = [];
    visibleProducts = [];
    activeCategoryId = null;
    currentPage = 1;
    searchQuery = '';
    errorMessage = null;
    loading = false;
    loadingMore = false;
    notifyListeners();
  }
}
