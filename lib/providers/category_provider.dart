import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/category_model.dart';
import 'package:packman_kot_app/repositories/category_repository.dart';

@lazySingleton
class CategoryProvider extends ChangeNotifier {
  CategoryProvider(this.categoryRepository);

  final ICategoryRepository categoryRepository;

  bool loading = false;
  String? errorMessage;
  MasterDataModel? masterData;
  String searchQuery = '';
  int selectedOrderTypeId = DEFAULT_ORDER_TYPE_ID;

  List<MenuCategory> get categories => masterData?.categories ?? const [];
  List<OrderTypeModel> get orderTypes => masterData?.orderTypes ?? const [];

  String get selectedOrderTypeName {
    for (final type in orderTypes) {
      if (type.orderTypeId == selectedOrderTypeId) {
        return type.orderType;
      }
    }
    switch (selectedOrderTypeId) {
      case 1:
        return 'DineIn';
      case 2:
        return 'TakeOut';
      case 3:
        return 'DriveThru';
      case 4:
        return 'Delivery';
      default:
        return 'TakeOut';
    }
  }

  List<MenuCategory> get filteredCategories {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return categories;
    return categories.where((cat) {
      return cat.categoryName.toLowerCase().contains(query) ||
          cat.arabicName.toLowerCase().contains(query) ||
          cat.categoryId.toString().contains(query);
    }).toList();
  }

  Future<void> fetchMasterData({bool forceRefresh = false}) async {
    if (loading) return;
    if (!forceRefresh && masterData != null && categories.isNotEmpty) return;

    try {
      loading = true;
      errorMessage = null;
      notifyListeners();

      final data = await categoryRepository.fetchMasterData();
      masterData = data;

      if (data.orderTypes.isNotEmpty &&
          !data.orderTypes.any((t) => t.orderTypeId == selectedOrderTypeId)) {
        selectedOrderTypeId = data.orderTypes.first.orderTypeId;
      }
    } catch (err) {
      errorMessage = err.toString().replaceFirst('Exception: ', '');
      debugPrint('ERROR while fetching master data ==> $err');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (searchQuery == query) return;
    searchQuery = query;
    notifyListeners();
  }

  void selectOrderType(int orderTypeId) {
    if (selectedOrderTypeId == orderTypeId) return;
    selectedOrderTypeId = orderTypeId;
    notifyListeners();
  }

  void reset() {
    masterData = null;
    errorMessage = null;
    searchQuery = '';
    selectedOrderTypeId = DEFAULT_ORDER_TYPE_ID;
    notifyListeners();
  }
}
