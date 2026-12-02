import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/pos_session.dart';

abstract class ISessionService {
  PosSession? get currentSession;
  String? get accessToken;
  bool get isAuthenticated;
  String get currencySymbol;
  int get decimalPart;
  String get zoneId;
  String get tenantId;

  Future<PosSession?> restoreSession();
  Future<void> saveSession(PosSession session);
  Future<void> clearSession();
}

@LazySingleton(as: ISessionService)
class SessionService implements ISessionService {
  PosSession? _currentSession;

  @override
  PosSession? get currentSession => _currentSession;

  @override
  String? get accessToken => _currentSession?.accessToken;

  @override
  bool get isAuthenticated =>
      _currentSession != null &&
      _currentSession!.accessToken.isNotEmpty &&
      !_currentSession!.isExpired;

  @override
  String get currencySymbol =>
      _currentSession?.currencySymbol ?? DEFAULT_CURRENCY_SYMBOL;

  @override
  int get decimalPart => _currentSession?.decimalPart ?? DEFAULT_DECIMAL_PLACES;

  @override
  String get zoneId => _currentSession?.zoneId ?? DEFAULT_ZONE_ID;

  @override
  String get tenantId => _currentSession?.tenantId ?? CLIENT_DB;

  Future<Box<PosSession>?> _openSessionBox() async {
    try {
      if (Hive.isBoxOpen(POS_SESSION_BOX)) {
        return Hive.box<PosSession>(POS_SESSION_BOX);
      }
      return await Hive.openBox<PosSession>(POS_SESSION_BOX);
    } catch (err) {
      debugPrint('SessionService Hive unavailable (falling back to memory): $err');
      return null;
    }
  }

  @override
  Future<PosSession?> restoreSession() async {
    if (_currentSession != null && !_currentSession!.isExpired) {
      return _currentSession;
    }
    try {
      final box = await _openSessionBox();
      if (box != null && box.isNotEmpty) {
        final stored = box.getAt(0);
        if (stored != null && !stored.isExpired && stored.accessToken.isNotEmpty) {
          _currentSession = stored;
          return _currentSession;
        }
        await box.clear();
      }
    } catch (err) {
      debugPrint('ERROR restoring POS session ==> $err');
    }
    return null;
  }

  @override
  Future<void> saveSession(PosSession session) async {
    _currentSession = session;
    try {
      final box = await _openSessionBox();
      if (box != null) {
        await box.clear();
        await box.add(session);
      }
    } catch (err) {
      debugPrint('ERROR persisting POS session ==> $err');
    }
  }

  @override
  Future<void> clearSession() async {
    _currentSession = null;
    try {
      final box = await _openSessionBox();
      if (box != null) {
        await box.clear();
      }
    } catch (err) {
      debugPrint('ERROR clearing POS session ==> $err');
    }
  }
}
