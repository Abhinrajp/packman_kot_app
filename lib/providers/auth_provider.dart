import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/model/pos_session.dart';
import 'package:packman_kot_app/repositories/auth_repository.dart';

@lazySingleton
class AuthProvider extends ChangeNotifier {
  AuthProvider(this.authRepository);

  final IAuthRepository authRepository;

  bool loading = false;
  PosSession? session;
  String? errorMessage;

  bool get isAuthenticated =>
      session != null && session!.accessToken.isNotEmpty && !session!.isExpired;

  Future<PosSession?> restoreSession() async {
    try {
      final restored = await authRepository.restoreSession();
      session = restored;
      notifyListeners();
      return restored;
    } catch (err) {
      debugPrint('ERROR WHILE RESTORING POS SESSION ==> $err');
      return null;
    }
  }

  Future<bool> posLogin({
    required int branchId,
    required int counterId,
    required int seriesId,
    required String password,
  }) async {
    if (loading) return false;
    try {
      loading = true;
      errorMessage = null;
      notifyListeners();

      final newSession = await authRepository.posLogin(
        branchId: branchId,
        counterId: counterId,
        seriesId: seriesId,
        password: password,
      );
      session = newSession;
      return true;
    } catch (err) {
      errorMessage = err.toString().replaceFirst('Exception: ', '');
      debugPrint('ERROR WHILE POS LOGIN ==> $err');
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logOut() async {
    try {
      await authRepository.logout();
      session = null;
      errorMessage = null;
      notifyListeners();
    } catch (err) {
      debugPrint('ERROR WHILE LOGOUT ==> $err');
    }
  }

  void clearError() {
    if (errorMessage != null) {
      errorMessage = null;
      notifyListeners();
    }
  }
}
