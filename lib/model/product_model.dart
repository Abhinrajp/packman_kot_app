import 'package:packman_kot_app/app/app_utils.dart';

class ProductModel {
  const ProductModel({
    required this.productId,
    required this.productName,
    this.arabicName = '',
    this.imageUrl,
    this.colorCode,
    required this.vatId,
    required this.vatValue,
    required this.price,
    this.unitId = 1,
    this.hasAlternatives = false,
    this.isLocked = false,
    this.promoPrice = 0,
    this.promoIsIncl = false,
    this.promoExpireAt,
  });

  final int productId;
  final String productName;
  final String arabicName;
  final String? imageUrl;
  final String? colorCode;
  final int vatId;
  final double vatValue;
  final double price;
  final int unitId;
  final bool hasAlternatives;
  final bool isLocked;
  final double promoPrice;
  final bool promoIsIncl;
  final String? promoExpireAt;

  bool get hasActivePromo {
    if (promoPrice <= 0) return false;
    if (promoExpireAt == null || promoExpireAt!.isEmpty) return true;
    final parsed = DateTime.tryParse(promoExpireAt!);
    if (parsed == null || parsed.year <= 1900) return false;
    return parsed.isAfter(DateTime.now());
  }

  double get effectivePrice => hasActivePromo ? promoPrice : price;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      productId: AppUtils.parseInt(json['productId']),
      productName: (json['productName'] ?? 'Item').toString().trim(),
      arabicName: (json['arabicName'] ?? '').toString().trim(),
      imageUrl: json['imageUrl']?.toString().trim(),
      colorCode: json['colorCode']?.toString().trim(),
      vatId: AppUtils.parseInt(json['vatId'], 1),
      vatValue: AppUtils.parseDouble(json['vatValue'], 0),
      price: AppUtils.parseDouble(json['price'], 0),
      unitId: AppUtils.parseInt(json['unitId'], 1),
      hasAlternatives: json['hasAlternatives'] == true,
      isLocked: json['isLocked'] == true,
      promoPrice: AppUtils.parseDouble(json['promoPrice'], 0),
      promoIsIncl: json['promoIsIncl'] == true,
      promoExpireAt: json['promoExpireAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'arabicName': arabicName,
      'imageUrl': imageUrl,
      'colorCode': colorCode,
      'vatId': vatId,
      'vatValue': vatValue,
      'price': price,
      'unitId': unitId,
      'hasAlternatives': hasAlternatives,
      'isLocked': isLocked,
      'promoPrice': promoPrice,
      'promoIsIncl': promoIsIncl,
      'promoExpireAt': promoExpireAt,
    };
  }
}
