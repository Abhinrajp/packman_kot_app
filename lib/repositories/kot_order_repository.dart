import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/model/kot_order_request.dart';
import 'package:packman_kot_app/model/kot_order_response.dart';
import 'package:packman_kot_app/services/api_client.dart';
import 'package:packman_kot_app/services/error_handling.dart';

abstract class IKotOrderRepository {
  String get createKotOrderApi;
  Future<KotOrderResponse> submitKotOrder(KotOrderRequest request);
}

@LazySingleton(as: IKotOrderRepository)
class KotOrderRepository implements IKotOrderRepository {
  KotOrderRepository(this._apiClient);

  final IApiClient _apiClient;

  @override
  String get createKotOrderApi => '/api/v1/menu/order';

  @override
  Future<KotOrderResponse> submitKotOrder(KotOrderRequest request) async {
    final json = await _apiClient.postJson(
      createKotOrderApi,
      requiresAuth: true,
      includeClientDb: true,
      body: request.toJson(),
    );

    final orderResponse = KotOrderResponse.fromJson(json);
    if (!orderResponse.isSuccess) {
      throw AppException(
        orderResponse.message.isNotEmpty
            ? orderResponse.message
            : 'Order submission failed.',
        statusCode: orderResponse.status,
      );
    }

    return orderResponse;
  }
}
