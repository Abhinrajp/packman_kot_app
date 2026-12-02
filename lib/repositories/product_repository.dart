import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/api_response.dart';
import 'package:packman_kot_app/model/product_model.dart';
import 'package:packman_kot_app/services/api_client.dart';
import 'package:packman_kot_app/services/error_handling.dart';
import 'package:packman_kot_app/services/session_service.dart';

abstract class IProductRepository {
  String productsApi({
    required int categoryId,
    required int subCategoryId,
  });

  Future<List<ProductModel>> fetchProducts({
    required int categoryId,
    int subCategoryId = DEFAULT_SUB_CATEGORY_ID,
    int orderTypeId = DEFAULT_ORDER_TYPE_ID,
    String? zoneId,
    bool providerOwnStatus = true,
  });
}

@LazySingleton(as: IProductRepository)
class ProductRepository implements IProductRepository {
  ProductRepository(this._apiClient, this._sessionService);

  final IApiClient _apiClient;
  final ISessionService _sessionService;

  @override
  String productsApi({
    required int categoryId,
    required int subCategoryId,
  }) =>
      '/api/v1/menu/categories/$categoryId/sub-categories/$subCategoryId/products';

  @override
  Future<List<ProductModel>> fetchProducts({
    required int categoryId,
    int subCategoryId = DEFAULT_SUB_CATEGORY_ID,
    int orderTypeId = DEFAULT_ORDER_TYPE_ID,
    String? zoneId,
    bool providerOwnStatus = true,
  }) async {
    final resolvedZone =
        (zoneId != null && zoneId.isNotEmpty) ? zoneId : _sessionService.zoneId;

    final json = await _apiClient.getJson(
      productsApi(categoryId: categoryId, subCategoryId: subCategoryId),
      requiresAuth: true,
      includeClientDb: true,
      queryParameters: {
        'orderTypeId': orderTypeId.toString(),
        'zoneId': resolvedZone,
        'providerOwnStatus': providerOwnStatus.toString(),
      },
    );

    final response = ApiResponse<List<ProductModel>>.fromJson(
      json,
      (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
              .toList();
        }
        if (raw is Map<String, dynamic> && raw['products'] is List) {
          return (raw['products'] as List)
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
              .toList();
        }
        return const <ProductModel>[];
      },
    );

    if (!response.isSuccess) {
      throw AppException(
        response.message.isNotEmpty
            ? response.message
            : 'Unable to load products for this category.',
        statusCode: response.status,
      );
    }

    return response.data ?? const <ProductModel>[];
  }
}
