class KotOrderDetailItem {
  const KotOrderDetailItem({
    required this.productId,
    required this.unitId,
    required this.qty,
    required this.price,
    required this.discPer,
    required this.discAmount,
    required this.serviceCharge,
    required this.levy,
    required this.vatId,
    required this.vatAmount,
    required this.netAmount,
    required this.mapId,
    required this.complimentaryStatus,
  });

  final int productId;
  final int unitId;
  final double qty;
  final double price;
  final double discPer;
  final double discAmount;
  final double serviceCharge;
  final double levy;
  final int vatId;
  final double vatAmount;
  final double netAmount;
  final int mapId;
  final bool complimentaryStatus;

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'unitId': unitId,
      'qty': qty,
      'price': price,
      'discPer': discPer,
      'discAmount': discAmount,
      'serviceCharge': serviceCharge,
      'levy': levy,
      'vatId': vatId,
      'vatAmount': vatAmount,
      'netAmount': netAmount,
      'mapId': mapId,
      'complimentaryStatus': complimentaryStatus,
    };
  }
}

class KotOrderModifierItem {
  const KotOrderModifierItem({
    required this.mapId,
    required this.modifierId,
    required this.qty,
    required this.price,
    required this.amount,
    required this.typeId,
  });

  final int mapId;
  final int modifierId;
  final double qty;
  final double price;
  final double amount;
  final int typeId;

  Map<String, dynamic> toJson() {
    return {
      'mapId': mapId,
      'modifierId': modifierId,
      'qty': qty,
      'price': price,
      'amount': amount,
      'typeId': typeId,
    };
  }
}

class KotOrderRequest {
  const KotOrderRequest({
    required this.voucherDate,
    required this.customerId,
    required this.employeeId,
    required this.dayId,
    required this.shiftId,
    required this.discAmount,
    required this.discPer,
    required this.serviceCharge,
    required this.levy,
    required this.vatExclAmount,
    required this.vatAmount,
    required this.netAmount,
    required this.orderTypeId,
    required this.sectionId,
    required this.tableId,
    required this.guestNo,
    required this.vehicleCustomerName,
    required this.vehicleNo,
    required this.addressId,
    required this.missedCall,
    required this.contactNo,
    required this.note,
    required this.change,
    required this.isComing,
    required this.comingTime,
    required this.providerNo,
    required this.deliveryCharge,
    required this.details,
    required this.modifiers,
  });

  final String voucherDate;
  final int customerId;
  final int employeeId;
  final int dayId;
  final int shiftId;
  final double discAmount;
  final double discPer;
  final double serviceCharge;
  final double levy;
  final double vatExclAmount;
  final double vatAmount;
  final double netAmount;
  final int orderTypeId;
  final int sectionId;
  final int tableId;
  final int guestNo;
  final String vehicleCustomerName;
  final String vehicleNo;
  final int addressId;
  final bool missedCall;
  final String contactNo;
  final String note;
  final String change;
  final bool isComing;
  final String comingTime;
  final String providerNo;
  final double deliveryCharge;
  final List<KotOrderDetailItem> details;
  final List<KotOrderModifierItem> modifiers;

  Map<String, dynamic> toJson() {
    return {
      'voucherDate': voucherDate,
      'customerId': customerId,
      'employeeId': employeeId,
      'dayId': dayId,
      'shiftId': shiftId,
      'discAmount': discAmount,
      'discPer': discPer,
      'serviceCharge': serviceCharge,
      'levy': levy,
      'vatExclAmount': vatExclAmount,
      'vatAmount': vatAmount,
      'netAmount': netAmount,
      'orderTypeId': orderTypeId,
      'sectionId': sectionId,
      'tableId': tableId,
      'guestNo': guestNo,
      'vehicleCustomerName': vehicleCustomerName,
      'vehicleNo': vehicleNo,
      'addressId': addressId,
      'missedCall': missedCall,
      'contactNo': contactNo,
      'note': note,
      'change': change,
      'isComing': isComing,
      'comingTime': comingTime,
      'providerNo': providerNo,
      'deliveryCharge': deliveryCharge,
      'details': details.map((e) => e.toJson()).toList(),
      'modifiers': modifiers.map((e) => e.toJson()).toList(),
    };
  }
}
