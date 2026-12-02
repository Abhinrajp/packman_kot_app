import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/model/api_response.dart';
import 'package:packman_kot_app/model/category_model.dart';
import 'package:packman_kot_app/services/api_client.dart';
import 'package:packman_kot_app/services/error_handling.dart';

abstract class ICategoryRepository {
  String get masterDataApi;
  Future<MasterDataModel> fetchMasterData();
}

@LazySingleton(as: ICategoryRepository)
class CategoryRepository implements ICategoryRepository {
  CategoryRepository(this._apiClient);

  final IApiClient _apiClient;

  @override
  String get masterDataApi => '/api/v1/menu/master-data';

  @override
  Future<MasterDataModel> fetchMasterData() async {
    final json = await _apiClient.getJson(
      masterDataApi,
      requiresAuth: true,
      includeClientDb: true,
    );

    final response = ApiResponse<MasterDataModel>.fromJson(
      json,
      (raw) => raw is Map<String, dynamic>
          ? MasterDataModel.fromJson(raw)
          : const MasterDataModel(
              categories: [],
              orderTypes: [],
              menus: [],
              paymodes: [],
            ),
    );

    if (!response.isSuccess) {
      throw AppException(
        response.message.isNotEmpty
            ? response.message
            : 'Unable to load menu categories.',
        statusCode: response.status,
      );
    }

    return response.data ??
        const MasterDataModel(
          categories: [],
          orderTypes: [],
          menus: [],
          paymodes: [],
        );
  }
}
