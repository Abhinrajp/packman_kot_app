class KotOrderResponse {
  const KotOrderResponse({
    required this.isSuccess,
    required this.message,
    this.orderId,
    this.kotNumber,
    this.voucherNo,
    this.tokenNo,
    this.status = 200,
    required this.submittedAt,
    this.rawData,
  });

  final bool isSuccess;
  final String message;
  final String? orderId;
  final String? kotNumber;
  final String? voucherNo;
  final String? tokenNo;
  final int status;
  final DateTime submittedAt;
  final Map<String, dynamic>? rawData;

  String get displayReference {
    if (kotNumber != null && kotNumber!.isNotEmpty) return 'KOT #$kotNumber';
    if (voucherNo != null && voucherNo!.isNotEmpty) return 'Voucher #$voucherNo';
    if (orderId != null && orderId!.isNotEmpty) return 'Order #$orderId';
    if (tokenNo != null && tokenNo!.isNotEmpty) return 'Token #$tokenNo';
    return 'KOT-${submittedAt.millisecondsSinceEpoch.toString().substring(7)}';
  }

  factory KotOrderResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final dataMap = data is Map<String, dynamic> ? data : <String, dynamic>{};

    String? pickField(List<String> keys) {
      for (final key in keys) {
        final v = dataMap[key] ?? json[key];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      if (data != null && data is! Map && data is! List) {
        final str = data.toString().trim();
        if (str.isNotEmpty) return str;
      }
      return null;
    }

    final status = (json['status'] is int) ? json['status'] as int : 200;
    final isSuccess = json.containsKey('isSuccess')
        ? json['isSuccess'] == true
        : (status >= 200 && status < 300);

    return KotOrderResponse(
      isSuccess: isSuccess,
      status: status,
      message: (json['message'] ??
              (isSuccess
                  ? 'KOT order submitted successfully'
                  : 'Failed to submit KOT order'))
          .toString(),
      orderId: pickField(['orderId', 'id', 'orderMasterId', 'kotOrderId']),
      kotNumber: pickField(['kotNo', 'kotNumber', 'kot_no']),
      voucherNo: pickField(['voucherNo', 'voucherNumber', 'invoiceNo']),
      tokenNo: pickField(['tokenNo', 'tokenNumber']),
      submittedAt: DateTime.now(),
      rawData: json,
    );
  }
}
