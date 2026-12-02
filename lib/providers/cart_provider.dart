import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/cart_item.dart';
import 'package:packman_kot_app/model/kot_order_request.dart';
import 'package:packman_kot_app/model/product_model.dart';
import 'package:packman_kot_app/services/session_service.dart';

@lazySingleton
class CartProvider extends ChangeNotifier {
  CartProvider(this._sessionService);

  final ISessionService _sessionService;

  final List<CartItem> _items = [];

  // Order metadata with sensible POS defaults
  int orderTypeId = DEFAULT_ORDER_TYPE_ID;
  int customerId = 1;
  int dayId = 1;
  int shiftId = 1;
  int sectionId = 0;
  int tableId = 0;
  int guestNo = 1;
  int addressId = 0;
  bool missedCall = false;
  bool isComing = false;
  String vehicleCustomerName = '';
  String vehicleNo = '';
  String contactNo = '';
  String note = '';
  String change = '';
  String providerNo = '';
  double orderDiscPer = 0;
  double orderServiceCharge = 0;
  double orderLevy = 0;
  double deliveryCharge = 0;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get uniqueProductCount => _items.length;
  int get totalItemCount => _items.fold<int>(0, (sum, item) => sum + item.qty);

  String get currencySymbol => _sessionService.currencySymbol;
  int get decimalPart => _sessionService.decimalPart;

  double get grossSubtotal => AppUtils.roundToDecimals(
    _items.fold<double>(0, (sum, item) => sum + item.grossAmount),
    decimalPart,
  );

  double get lineDiscountTotal => AppUtils.roundToDecimals(
    _items.fold<double>(0, (sum, item) => sum + item.discAmount),
    decimalPart,
  );

  double get orderDiscountAmount {
    if (orderDiscPer <= 0) return 0;
    final base = grossSubtotal - lineDiscountTotal;
    if (base <= 0) return 0;
    return AppUtils.roundToDecimals(base * (orderDiscPer / 100), decimalPart);
  }

  double get totalDiscountAmount => AppUtils.roundToDecimals(
    lineDiscountTotal + orderDiscountAmount,
    decimalPart,
  );

  double get vatExclAmount {
    final linesExcl = _items.fold<double>(
      0,
      (sum, item) => sum + item.vatExclAmount,
    );
    final afterOrderDisc = linesExcl - orderDiscountAmount;
    return AppUtils.roundToDecimals(
      afterOrderDisc < 0 ? 0 : afterOrderDisc,
      decimalPart,
    );
  }

  double get vatAmount {
    if (_items.isEmpty) return 0;
    final rawVat = _items.fold<double>(0, (sum, item) => sum + item.vatAmount);
    if (orderDiscPer > 0 && orderDiscPer <= 100) {
      return AppUtils.roundToDecimals(
        rawVat * (1 - orderDiscPer / 100),
        decimalPart,
      );
    }
    return AppUtils.roundToDecimals(rawVat, decimalPart);
  }

  double get serviceChargeTotal => AppUtils.roundToDecimals(
    orderServiceCharge +
        _items.fold<double>(0, (sum, item) => sum + item.serviceCharge),
    decimalPart,
  );

  double get levyTotal => AppUtils.roundToDecimals(
    orderLevy + _items.fold<double>(0, (sum, item) => sum + item.levy),
    decimalPart,
  );

  double get netAmount => AppUtils.roundToDecimals(
    vatExclAmount + vatAmount + serviceChargeTotal + levyTotal + deliveryCharge,
    decimalPart,
  );

  int quantityForProduct(int productId) {
    final index = _items.indexWhere((i) => i.product.productId == productId);
    if (index == -1) return 0;
    return _items[index].qty;
  }

  CartItem? itemForProduct(int productId) {
    final index = _items.indexWhere((i) => i.product.productId == productId);
    if (index == -1) return null;
    return _items[index];
  }

  void addProduct(ProductModel product, {String note = ''}) {
    final index = _items.indexWhere(
      (i) => i.product.productId == product.productId,
    );
    if (index != -1) {
      final existing = _items[index];
      _items[index] = existing.copyWith(
        qty: existing.qty + 1,
        note: note.isNotEmpty ? note : existing.note,
      );
    } else {
      _items.add(CartItem(product: product, qty: 1, note: note));
    }
    notifyListeners();
  }

  void incrementProduct(ProductModel product) {
    addProduct(product);
  }

  void decrementProduct(int productId) {
    final index = _items.indexWhere((i) => i.product.productId == productId);
    if (index == -1) return;
    final current = _items[index];
    if (current.qty <= 1) {
      _items.removeAt(index);
    } else {
      _items[index] = current.copyWith(qty: current.qty - 1);
    }
    notifyListeners();
  }

  void removeProduct(int productId) {
    _items.removeWhere((i) => i.product.productId == productId);
    notifyListeners();
  }

  void updateItemNote(int productId, String itemNote) {
    final index = _items.indexWhere((i) => i.product.productId == productId);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(note: itemNote.trim());
    notifyListeners();
  }

  void toggleItemComplimentary(int productId) {
    final index = _items.indexWhere((i) => i.product.productId == productId);
    if (index == -1) return;
    final current = _items[index];
    _items[index] = current.copyWith(
      complimentaryStatus: !current.complimentaryStatus,
    );
    notifyListeners();
  }

  void setOrderTypeId(int newOrderTypeId) {
    if (orderTypeId == newOrderTypeId) return;
    orderTypeId = newOrderTypeId;
    notifyListeners();
  }

  void updateOrderMetadata({
    int? orderTypeId,
    int? sectionId,
    int? tableId,
    int? guestNo,
    int? customerId,
    int? dayId,
    int? shiftId,
    int? addressId,
    bool? missedCall,
    bool? isComing,
    String? vehicleCustomerName,
    String? vehicleNo,
    String? contactNo,
    String? note,
    String? change,
    String? providerNo,
    double? orderDiscPer,
    double? orderServiceCharge,
    double? orderLevy,
    double? deliveryCharge,
  }) {
    if (orderTypeId != null) this.orderTypeId = orderTypeId;
    if (sectionId != null) this.sectionId = sectionId;
    if (tableId != null) this.tableId = tableId;
    if (guestNo != null) this.guestNo = guestNo;
    if (customerId != null) this.customerId = customerId;
    if (dayId != null) this.dayId = dayId;
    if (shiftId != null) this.shiftId = shiftId;
    if (addressId != null) this.addressId = addressId;
    if (missedCall != null) this.missedCall = missedCall;
    if (isComing != null) this.isComing = isComing;
    if (vehicleCustomerName != null) {
      this.vehicleCustomerName = vehicleCustomerName;
    }
    if (vehicleNo != null) this.vehicleNo = vehicleNo;
    if (contactNo != null) this.contactNo = contactNo;
    if (note != null) this.note = note;
    if (change != null) this.change = change;
    if (providerNo != null) this.providerNo = providerNo;
    if (orderDiscPer != null) this.orderDiscPer = orderDiscPer;
    if (orderServiceCharge != null) {
      this.orderServiceCharge = orderServiceCharge;
    }
    if (orderLevy != null) this.orderLevy = orderLevy;
    if (deliveryCharge != null) this.deliveryCharge = deliveryCharge;
    notifyListeners();
  }

  KotOrderRequest buildKotOrderRequest() {
    final now = DateTime.now();
    final details = <KotOrderDetailItem>[];
    final modifiers = <KotOrderModifierItem>[];
    final itemNotes = <String>[];

    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final mapId = i + 1;

      details.add(
        KotOrderDetailItem(
          productId: item.product.productId,
          unitId: item.resolvedUnitId,
          qty: item.qty.toDouble(),
          price: AppUtils.roundToDecimals(item.unitPrice, decimalPart),
          discPer: AppUtils.roundToDecimals(item.discPer, decimalPart),
          discAmount: item.discAmount,
          serviceCharge: item.serviceCharge,
          levy: item.levy,
          vatId: item.product.vatId,
          vatAmount: item.vatAmount,
          netAmount: item.netAmount,
          mapId: mapId,
          complimentaryStatus: item.complimentaryStatus,
        ),
      );

      for (final mod in item.modifiers) {
        modifiers.add(
          KotOrderModifierItem(
            mapId: mapId,
            modifierId: mod.modifierId,
            qty: mod.qty,
            price: mod.price,
            amount: mod.amount,
            typeId: mod.typeId,
          ),
        );
      }

      if (item.note.trim().isNotEmpty) {
        itemNotes.add('${item.product.productName}: ${item.note.trim()}');
      }
    }

    final combinedNotes = <String>[
      if (note.trim().isNotEmpty) note.trim(),
      ...itemNotes,
    ].join(' | ');

    final employeeId = _sessionService.currentSession?.userId ?? 1;

    return KotOrderRequest(
      voucherDate: AppUtils.formatVoucherDate(now),
      customerId: customerId,
      employeeId: employeeId,
      dayId: dayId,
      shiftId: shiftId,
      discAmount: totalDiscountAmount,
      discPer: AppUtils.roundToDecimals(orderDiscPer, decimalPart),
      serviceCharge: serviceChargeTotal,
      levy: levyTotal,
      vatExclAmount: vatExclAmount,
      vatAmount: vatAmount,
      netAmount: netAmount,
      orderTypeId: orderTypeId,
      sectionId: sectionId,
      tableId: tableId,
      guestNo: guestNo,
      vehicleCustomerName: vehicleCustomerName.trim(),
      vehicleNo: vehicleNo.trim(),
      addressId: addressId,
      missedCall: missedCall,
      contactNo: contactNo.trim(),
      note: combinedNotes,
      change: change.trim(),
      isComing: isComing,
      comingTime: now.toUtc().toIso8601String(),
      providerNo: providerNo.trim(),
      deliveryCharge: AppUtils.roundToDecimals(deliveryCharge, decimalPart),
      details: details,
      modifiers: modifiers,
    );
  }

  void clearCart() {
    _items.clear();
    note = '';
    orderDiscPer = 0;
    orderServiceCharge = 0;
    orderLevy = 0;
    deliveryCharge = 0;
    vehicleCustomerName = '';
    vehicleNo = '';
    contactNo = '';
    change = '';
    providerNo = '';
    notifyListeners();
  }
}
