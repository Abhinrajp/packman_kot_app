import 'package:hive/hive.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/constants.dart';

class PosSession extends HiveObject {
  PosSession({
    required this.accessToken,
    required this.expiresAt,
    required this.userId,
    required this.userName,
    required this.isMaster,
    required this.branchId,
    required this.counterId,
    required this.seriesId,
    required this.role,
    required this.tenantId,
    required this.decimalPart,
    required this.currencySymbol,
    required this.zoneId,
  });

  final String accessToken;
  final String expiresAt;
  final int userId;
  final String userName;
  final bool isMaster;
  final int branchId;
  final int counterId;
  final int seriesId;
  final String role;
  final String tenantId;
  final int decimalPart;
  final String currencySymbol;
  final String zoneId;

  bool get isExpired {
    final parsed = DateTime.tryParse(expiresAt);
    if (parsed == null) return false;
    return DateTime.now().toUtc().isAfter(parsed.toUtc());
  }

  factory PosSession.fromLoginResponse(
    Map<String, dynamic> json, {
    required int branchId,
    required int counterId,
    required int seriesId,
  }) {
    final payload = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final sessionMap = payload['session'] is Map<String, dynamic>
        ? payload['session'] as Map<String, dynamic>
        : <String, dynamic>{};
    final userMap = payload['user'] is Map<String, dynamic>
        ? payload['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    final companyMap = payload['company'] is Map<String, dynamic>
        ? payload['company'] as Map<String, dynamic>
        : <String, dynamic>{};

    return PosSession(
      accessToken:
          (payload['accessToken'] ?? payload['token'] ?? '').toString(),
      expiresAt: (sessionMap['expiresAt'] ?? '').toString(),
      userId: AppUtils.parseInt(userMap['userId'], 1),
      userName: (userMap['userName'] ?? 'POS User').toString(),
      isMaster: userMap['isMaster'] == true,
      branchId: branchId,
      counterId: counterId,
      seriesId: seriesId,
      role: (payload['role'] ?? 'Cashier').toString(),
      tenantId: (payload['tenantId'] ?? CLIENT_DB).toString(),
      decimalPart: AppUtils.parseInt(
        companyMap['decimalPart'],
        DEFAULT_DECIMAL_PLACES,
      ),
      currencySymbol:
          (companyMap['currencySymbol'] ?? DEFAULT_CURRENCY_SYMBOL).toString(),
      zoneId: (companyMap['zoneId'] ?? DEFAULT_ZONE_ID).toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accessToken': accessToken,
      'expiresAt': expiresAt,
      'userId': userId,
      'userName': userName,
      'isMaster': isMaster,
      'branchId': branchId,
      'counterId': counterId,
      'seriesId': seriesId,
      'role': role,
      'tenantId': tenantId,
      'decimalPart': decimalPart,
      'currencySymbol': currencySymbol,
      'zoneId': zoneId,
    };
  }
}

class PosSessionAdapter extends TypeAdapter<PosSession> {
  @override
  final int typeId = 0;

  @override
  PosSession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PosSession(
      accessToken: (fields[0] ?? '') as String,
      expiresAt: (fields[1] ?? '') as String,
      userId: (fields[2] ?? 1) as int,
      userName: (fields[3] ?? 'POS User') as String,
      isMaster: (fields[4] ?? false) as bool,
      branchId: (fields[5] ?? DEFAULT_BRANCH_ID) as int,
      counterId: (fields[6] ?? DEFAULT_COUNTER_ID) as int,
      seriesId: (fields[7] ?? DEFAULT_SERIES_ID) as int,
      role: (fields[8] ?? 'Cashier') as String,
      tenantId: (fields[9] ?? CLIENT_DB) as String,
      decimalPart: (fields[10] ?? DEFAULT_DECIMAL_PLACES) as int,
      currencySymbol: (fields[11] ?? DEFAULT_CURRENCY_SYMBOL) as String,
      zoneId: (fields[12] ?? DEFAULT_ZONE_ID) as String,
    );
  }

  @override
  void write(BinaryWriter writer, PosSession obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.accessToken)
      ..writeByte(1)
      ..write(obj.expiresAt)
      ..writeByte(2)
      ..write(obj.userId)
      ..writeByte(3)
      ..write(obj.userName)
      ..writeByte(4)
      ..write(obj.isMaster)
      ..writeByte(5)
      ..write(obj.branchId)
      ..writeByte(6)
      ..write(obj.counterId)
      ..writeByte(7)
      ..write(obj.seriesId)
      ..writeByte(8)
      ..write(obj.role)
      ..writeByte(9)
      ..write(obj.tenantId)
      ..writeByte(10)
      ..write(obj.decimalPart)
      ..writeByte(11)
      ..write(obj.currencySymbol)
      ..writeByte(12)
      ..write(obj.zoneId);
  }
}
