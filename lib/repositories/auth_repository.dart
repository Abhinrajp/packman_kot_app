import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/pos_session.dart';
import 'package:packman_kot_app/services/api_client.dart';
import 'package:packman_kot_app/services/error_handling.dart';
import 'package:packman_kot_app/services/session_service.dart';

abstract class IAuthRepository {
  PosSession? get session;
  String get posLoginApi;

  Future<PosSession?> restoreSession();
  Future<PosSession> posLogin({
    required int branchId,
    required int counterId,
    required int seriesId,
    required String password,
  });
  Future<bool> logout();
}

@LazySingleton(as: IAuthRepository)
class AuthRepository implements IAuthRepository {
  AuthRepository(this._apiClient, this._sessionService);

  final IApiClient _apiClient;
  final ISessionService _sessionService;

  @override
  PosSession? get session => _sessionService.currentSession;

  @override
  String get posLoginApi => '/api/v1/auth/pos-login';

  @override
  Future<PosSession?> restoreSession() {
    return _sessionService.restoreSession();
  }

  @override
  Future<PosSession> posLogin({
    required int branchId,
    required int counterId,
    required int seriesId,
    required String password,
  }) async {
    final json = await _apiClient.postJson(
      posLoginApi,
      requiresAuth: false,
      includeClientDb: true,
      headers: const {'clientDb': CLIENT_DB},
      body: {
        'branchId': branchId,
        'counterId': counterId,
        'seriesId': seriesId,
        'password': password,
      },
    );

    final posSession = PosSession.fromLoginResponse(
      json,
      branchId: branchId,
      counterId: counterId,
      seriesId: seriesId,
    );

    if (posSession.accessToken.isEmpty) {
      throw const AppException(
        'Login succeeded but no access token was returned by the server.',
      );
    }

    await _sessionService.saveSession(posSession);
    return posSession;
  }

  @override
  Future<bool> logout() async {
    await _sessionService.clearSession();
    return true;
  }
}
