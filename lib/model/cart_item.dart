import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/model/product_model.dart';

class CartModifier {
  const CartModifier({
    required this.modifierId,
    required this.name,
    this.qty = 1,
    this.price = 0,
    this.typeId = 1,
  });

  final int modifierId;
  final String name;
  final double qty;
  final double price;
  final int typeId;

  double get amount => AppUtils.roundToDecimals(qty * price);
}

class CartItem {
  const CartItem({
    required this.product,
    required this.qty,
    this.unitId,
    this.discPer = 0,
    this.serviceCharge = 0,
    this.levy = 0,
    this.complimentaryStatus = false,
    this.note = '',
    this.modifiers = const [],
  });

  final ProductModel product;
  final int qty;
  final int? unitId;
  final double discPer;
  final double serviceCharge;
  final double levy;
  final bool complimentaryStatus;
  final String note;
  final List<CartModifier> modifiers;

  int get resolvedUnitId => unitId ?? product.unitId;

  double get unitPrice => product.effectivePrice;

  double get modifiersTotal => AppUtils.roundToDecimals(
        modifiers.fold<double>(0, (sum, m) => sum + m.amount),
      );

  double get grossAmount => AppUtils.roundToDecimals(
        (unitPrice * qty) + modifiersTotal,
      );

  double get discAmount {
    if (complimentaryStatus || discPer <= 0) return 0;
    return AppUtils.roundToDecimals(grossAmount * (discPer / 100));
  }

  double get vatExclAmount {
    if (complimentaryStatus) return 0;
    final taxable = grossAmount - discAmount;
    return AppUtils.roundToDecimals(taxable < 0 ? 0 : taxable);
  }

  double get vatAmount {
    if (complimentaryStatus || product.vatValue <= 0) return 0;
    return AppUtils.roundToDecimals(vatExclAmount * (product.vatValue / 100));
  }

  double get netAmount {
    if (complimentaryStatus) return 0;
    return AppUtils.roundToDecimals(
      vatExclAmount + vatAmount + serviceCharge + levy,
    );
  }

  CartItem copyWith({
    ProductModel? product,
    int? qty,
    int? unitId,
    double? discPer,
    double? serviceCharge,
    double? levy,
    bool? complimentaryStatus,
    String? note,
    List<CartModifier>? modifiers,
  }) {
    return CartItem(
      product: product ?? this.product,
      qty: qty ?? this.qty,
      unitId: unitId ?? this.unitId,
      discPer: discPer ?? this.discPer,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      levy: levy ?? this.levy,
      complimentaryStatus: complimentaryStatus ?? this.complimentaryStatus,
      note: note ?? this.note,
      modifiers: modifiers ?? this.modifiers,
    );
  }
}
