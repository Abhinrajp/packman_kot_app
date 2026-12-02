import 'package:packman_kot_app/app/app_utils.dart';

class MenuCategory {
  const MenuCategory({
    required this.categoryId,
    required this.categoryName,
    this.arabicName = '',
    this.imageUrl = '',
    this.colorCode = '',
    this.subCategoryId = 0,
  });

  final int categoryId;
  final String categoryName;
  final String arabicName;
  final String imageUrl;
  final String colorCode;
  final int subCategoryId;

  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    return MenuCategory(
      categoryId: AppUtils.parseInt(json['categoryId']),
      categoryName: (json['categoryName'] ?? 'Category').toString().trim(),
      arabicName: (json['arabicName'] ?? '').toString().trim(),
      imageUrl: (json['imageUrl'] ?? '').toString().trim(),
      colorCode: (json['colorCode'] ?? '').toString().trim(),
      subCategoryId: AppUtils.parseInt(json['subCategoryId'], 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categoryId': categoryId,
      'categoryName': categoryName,
      'arabicName': arabicName,
      'imageUrl': imageUrl,
      'colorCode': colorCode,
      'subCategoryId': subCategoryId,
    };
  }
}

class OrderTypeModel {
  const OrderTypeModel({
    required this.orderTypeId,
    required this.orderType,
    this.paymodeId = 1,
    this.postAccountId = 1,
  });

  final int orderTypeId;
  final String orderType;
  final int paymodeId;
  final int postAccountId;

  factory OrderTypeModel.fromJson(Map<String, dynamic> json) {
    return OrderTypeModel(
      orderTypeId: AppUtils.parseInt(json['orderTypeId'], 2),
      orderType: (json['orderType'] ?? 'TakeOut').toString().trim(),
      paymodeId: AppUtils.parseInt(json['paymodeId'], 1),
      postAccountId: AppUtils.parseInt(json['postAccountId'], 1),
    );
  }
}

class MenuGroupModel {
  const MenuGroupModel({
    required this.menuId,
    required this.menuName,
    this.arabicName = '',
  });

  final int menuId;
  final String menuName;
  final String arabicName;

  factory MenuGroupModel.fromJson(Map<String, dynamic> json) {
    return MenuGroupModel(
      menuId: AppUtils.parseInt(json['menuId']),
      menuName: (json['menuName'] ?? '').toString().trim(),
      arabicName: (json['arabicName'] ?? '').toString().trim(),
    );
  }
}

class PaymodeModel {
  const PaymodeModel({
    required this.paymodeId,
    required this.paymodeName,
  });

  final int paymodeId;
  final String paymodeName;

  factory PaymodeModel.fromJson(Map<String, dynamic> json) {
    return PaymodeModel(
      paymodeId: AppUtils.parseInt(json['paymodeId']),
      paymodeName: (json['paymodeName'] ?? '').toString().trim(),
    );
  }
}

class MasterDataModel {
  const MasterDataModel({
    required this.categories,
    required this.orderTypes,
    required this.menus,
    required this.paymodes,
  });

  final List<MenuCategory> categories;
  final List<OrderTypeModel> orderTypes;
  final List<MenuGroupModel> menus;
  final List<PaymodeModel> paymodes;

  factory MasterDataModel.fromJson(Map<String, dynamic> json) {
    final categoriesRaw = json['categories'];
    final orderTypesRaw = json['orderTypes'];
    final menuRaw = json['menu'];
    final paymodesRaw = json['paymodes'];

    return MasterDataModel(
      categories: categoriesRaw is List
          ? categoriesRaw
              .whereType<Map<String, dynamic>>()
              .map(MenuCategory.fromJson)
              .toList()
          : const [],
      orderTypes: orderTypesRaw is List
          ? orderTypesRaw
              .whereType<Map<String, dynamic>>()
              .map(OrderTypeModel.fromJson)
              .toList()
          : const [],
      menus: menuRaw is List
          ? menuRaw
              .whereType<Map<String, dynamic>>()
              .map(MenuGroupModel.fromJson)
              .toList()
          : const [],
      paymodes: paymodesRaw is List
          ? paymodesRaw
              .whereType<Map<String, dynamic>>()
              .map(PaymodeModel.fromJson)
              .toList()
          : const [],
    );
  }
}
