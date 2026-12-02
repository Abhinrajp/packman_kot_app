enum KotPrintMode {
  systemPdfThermal,
  networkEscPos,
}

enum KotPrintStatus {
  idle,
  printing,
  printed,
  fallbackPreview,
  failed,
}

class PrinterConfig {
  const PrinterConfig({
    this.mode = KotPrintMode.systemPdfThermal,
    this.host = '',
    this.port = 9100,
    this.autoPrintOnSuccess = true,
  });

  final KotPrintMode mode;
  final String host;
  final int port;
  final bool autoPrintOnSuccess;

  bool get hasNetworkTarget => host.trim().isNotEmpty && port > 0;

  PrinterConfig copyWith({
    KotPrintMode? mode,
    String? host,
    int? port,
    bool? autoPrintOnSuccess,
  }) {
    return PrinterConfig(
      mode: mode ?? this.mode,
      host: host ?? this.host,
      port: port ?? this.port,
      autoPrintOnSuccess: autoPrintOnSuccess ?? this.autoPrintOnSuccess,
    );
  }
}

class KotPrintResult {
  const KotPrintResult({
    required this.status,
    required this.message,
    required this.formattedReceiptText,
    required this.printedAt,
    this.escPosByteCount = 0,
    this.printerTarget,
  });

  final KotPrintStatus status;
  final String message;
  final String formattedReceiptText;
  final DateTime printedAt;
  final int escPosByteCount;
  final String? printerTarget;

  bool get isSuccess => status == KotPrintStatus.printed;
}
