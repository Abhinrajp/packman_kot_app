import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/cart_item.dart';
import 'package:packman_kot_app/model/kot_order_request.dart';
import 'package:packman_kot_app/model/kot_order_response.dart';
import 'package:packman_kot_app/model/kot_print_result.dart';
import 'package:packman_kot_app/model/pos_session.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class KotTicketData {
  const KotTicketData({
    required this.orderResponse,
    required this.orderRequest,
    required this.items,
    required this.orderTypeName,
    this.session,
    this.currencySymbol = DEFAULT_CURRENCY_SYMBOL,
    this.decimalPart = DEFAULT_DECIMAL_PLACES,
  });

  final KotOrderResponse orderResponse;
  final KotOrderRequest orderRequest;
  final List<CartItem> items;
  final String orderTypeName;
  final PosSession? session;
  final String currencySymbol;
  final int decimalPart;
}

abstract class IKotPrinterService {
  PrinterConfig get config;
  void updateConfig(PrinterConfig newConfig);
  String buildFormattedReceiptText(KotTicketData ticket);
  Uint8List buildEscPosBytes(KotTicketData ticket);
  Future<Uint8List> buildThermalPdfBytes(KotTicketData ticket);
  Future<KotPrintResult> printKot(KotTicketData ticket);
  Future<KotPrintResult> openSystemPrintDialog(KotTicketData ticket);
}

@LazySingleton(as: IKotPrinterService)
class KotPrinterService implements IKotPrinterService {
  PrinterConfig _config = const PrinterConfig();

  @override
  PrinterConfig get config => _config;

  @override
  void updateConfig(PrinterConfig newConfig) {
    _config = newConfig;
  }

  @override
  String buildFormattedReceiptText(KotTicketData ticket) {
    final buf = StringBuffer();
    const divider = '------------------------------------------';
    const doubleDivider = '==========================================';

    buf.writeln(doubleDivider);
    buf.writeln('          KITCHEN ORDER TICKET');
    buf.writeln('             PACKMAN POS KOT');
    buf.writeln(doubleDivider);
    buf.writeln('Ref     : ${ticket.orderResponse.displayReference}');
    buf.writeln('Date    : ${AppUtils.formatReceiptTime(ticket.orderResponse.submittedAt)}');
    buf.writeln('Type    : ${ticket.orderTypeName}');
    if (ticket.session != null) {
      buf.writeln(
        'Branch  : ${ticket.session!.branchId}   Counter: ${ticket.session!.counterId}',
      );
      buf.writeln('Cashier : ${ticket.session!.userName}');
    }
    if (ticket.orderRequest.tableId > 0) {
      buf.writeln(
        'Table   : ${ticket.orderRequest.tableId}   Guests: ${ticket.orderRequest.guestNo}',
      );
    } else if (ticket.orderRequest.guestNo > 0) {
      buf.writeln('Guests  : ${ticket.orderRequest.guestNo}');
    }
    if (ticket.orderRequest.vehicleCustomerName.trim().isNotEmpty) {
      buf.writeln('Customer: ${ticket.orderRequest.vehicleCustomerName.trim()}');
    }
    if (ticket.orderRequest.vehicleNo.trim().isNotEmpty) {
      buf.writeln('Vehicle : ${ticket.orderRequest.vehicleNo.trim()}');
    }
    if (ticket.orderRequest.contactNo.trim().isNotEmpty) {
      buf.writeln('Contact : ${ticket.orderRequest.contactNo.trim()}');
    }

    buf.writeln(divider);
    buf.writeln('QTY  ITEM                            TOTAL');
    buf.writeln(divider);

    for (final item in ticket.items) {
      final qtyStr = '${item.qty}x'.padRight(5);
      final totalStr = AppUtils.formatAmount(
        item.netAmount,
        decimals: ticket.decimalPart,
      ).padLeft(10);
      final nameMax = 27;
      final itemName = item.product.productName.length > nameMax
          ? '${item.product.productName.substring(0, nameMax - 1)}…'
          : item.product.productName.padRight(nameMax);
      buf.writeln('$qtyStr$itemName$totalStr');

      if (item.complimentaryStatus) {
        buf.writeln('     [COMPLIMENTARY]');
      }
      for (final mod in item.modifiers) {
        buf.writeln('     + ${mod.name} (x${mod.qty.toStringAsFixed(0)})');
      }
      if (item.note.trim().isNotEmpty) {
        buf.writeln('     Note: ${item.note.trim()}');
      }
    }

    buf.writeln(divider);
    buf.writeln(
      'Subtotal (Excl VAT): ${AppUtils.formatCurrency(ticket.orderRequest.vatExclAmount, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
    );
    if (ticket.orderRequest.discAmount > 0) {
      buf.writeln(
        'Discount           : -${AppUtils.formatCurrency(ticket.orderRequest.discAmount, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
      );
    }
    if (ticket.orderRequest.serviceCharge > 0) {
      buf.writeln(
        'Service Charge     : ${AppUtils.formatCurrency(ticket.orderRequest.serviceCharge, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
      );
    }
    if (ticket.orderRequest.deliveryCharge > 0) {
      buf.writeln(
        'Delivery Charge    : ${AppUtils.formatCurrency(ticket.orderRequest.deliveryCharge, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
      );
    }
    buf.writeln(
      'VAT                : ${AppUtils.formatCurrency(ticket.orderRequest.vatAmount, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
    );
    buf.writeln(
      'NET TOTAL          : ${AppUtils.formatCurrency(ticket.orderRequest.netAmount, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
    );

    if (ticket.orderRequest.note.trim().isNotEmpty) {
      buf.writeln(divider);
      buf.writeln('ORDER NOTE: ${ticket.orderRequest.note.trim()}');
    }

    buf.writeln(doubleDivider);
    buf.writeln('          ** SEND TO KITCHEN **');
    buf.writeln(doubleDivider);
    return buf.toString();
  }

  @override
  Uint8List buildEscPosBytes(KotTicketData ticket) {
    final bytes = <int>[];
    // ESC @ - Initialize printer
    bytes.addAll([0x1B, 0x40]);
    // ESC a 1 - Center align
    bytes.addAll([0x1B, 0x61, 0x01]);
    // ESC E 1 - Bold ON
    bytes.addAll([0x1B, 0x45, 0x01]);
    // GS ! 0x11 - Double width & height
    bytes.addAll([0x1D, 0x21, 0x11]);
    bytes.addAll(utf8.encode('KITCHEN KOT\n'));
    // GS ! 0x00 - Normal size
    bytes.addAll([0x1D, 0x21, 0x00]);
    bytes.addAll(
      utf8.encode('${ticket.orderResponse.displayReference}\n'),
    );
    // ESC E 0 - Bold OFF, ESC a 0 - Left align
    bytes.addAll([0x1B, 0x45, 0x00, 0x1B, 0x61, 0x00]);
    bytes.addAll(utf8.encode('${buildFormattedReceiptText(ticket)}\n\n\n'));
    // GS V 66 0 - Feed & partial cut
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]);
    return Uint8List.fromList(bytes);
  }

  @override
  Future<Uint8List> buildThermalPdfBytes(KotTicketData ticket) async {
    final doc = pw.Document();
    final monoStyle = pw.TextStyle(
      font: pw.Font.courier(),
      fontSize: 8.5,
    );
    final boldMonoStyle = pw.TextStyle(
      font: pw.Font.courierBold(),
      fontSize: 9.5,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  'KITCHEN ORDER TICKET',
                  style: pw.TextStyle(
                    font: pw.Font.courierBold(),
                    fontSize: 13,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  ticket.orderResponse.displayReference,
                  style: boldMonoStyle,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.7),
              pw.Text(
                'Date : ${AppUtils.formatReceiptTime(ticket.orderResponse.submittedAt)}',
                style: monoStyle,
              ),
              pw.Text('Type : ${ticket.orderTypeName}', style: monoStyle),
              if (ticket.session != null)
                pw.Text(
                  'Branch: ${ticket.session!.branchId} | Counter: ${ticket.session!.counterId} | ${ticket.session!.userName}',
                  style: monoStyle,
                ),
              if (ticket.orderRequest.tableId > 0)
                pw.Text(
                  'Table: ${ticket.orderRequest.tableId} | Guests: ${ticket.orderRequest.guestNo}',
                  style: monoStyle,
                ),
              if (ticket.orderRequest.vehicleCustomerName.trim().isNotEmpty)
                pw.Text(
                  'Customer: ${ticket.orderRequest.vehicleCustomerName.trim()}',
                  style: monoStyle,
                ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.7),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('QTY  ITEM', style: boldMonoStyle),
                  pw.Text('AMOUNT', style: boldMonoStyle),
                ],
              ),
              pw.SizedBox(height: 4),
              ...ticket.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              '${item.qty}x ${item.product.productName}',
                              style: boldMonoStyle,
                            ),
                          ),
                          pw.Text(
                            AppUtils.formatAmount(
                              item.netAmount,
                              decimals: ticket.decimalPart,
                            ),
                            style: monoStyle,
                          ),
                        ],
                      ),
                      if (item.note.trim().isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(left: 14, top: 1),
                          child: pw.Text(
                            'Note: ${item.note.trim()}',
                            style: monoStyle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.7),
              _pdfRow(
                'Subtotal (Excl VAT)',
                AppUtils.formatCurrency(
                  ticket.orderRequest.vatExclAmount,
                  symbol: ticket.currencySymbol,
                  decimals: ticket.decimalPart,
                ),
                monoStyle,
              ),
              if (ticket.orderRequest.discAmount > 0)
                _pdfRow(
                  'Discount',
                  '-${AppUtils.formatCurrency(ticket.orderRequest.discAmount, symbol: ticket.currencySymbol, decimals: ticket.decimalPart)}',
                  monoStyle,
                ),
              if (ticket.orderRequest.serviceCharge > 0)
                _pdfRow(
                  'Service Charge',
                  AppUtils.formatCurrency(
                    ticket.orderRequest.serviceCharge,
                    symbol: ticket.currencySymbol,
                    decimals: ticket.decimalPart,
                  ),
                  monoStyle,
                ),
              _pdfRow(
                'VAT',
                AppUtils.formatCurrency(
                  ticket.orderRequest.vatAmount,
                  symbol: ticket.currencySymbol,
                  decimals: ticket.decimalPart,
                ),
                monoStyle,
              ),
              pw.SizedBox(height: 2),
              _pdfRow(
                'NET TOTAL',
                AppUtils.formatCurrency(
                  ticket.orderRequest.netAmount,
                  symbol: ticket.currencySymbol,
                  decimals: ticket.decimalPart,
                ),
                boldMonoStyle,
              ),
              if (ticket.orderRequest.note.trim().isNotEmpty) ...[
                pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.7),
                pw.Text(
                  'ORDER NOTE: ${ticket.orderRequest.note.trim()}',
                  style: boldMonoStyle,
                ),
              ],
              pw.SizedBox(height: 8),
              pw.Center(
                child: pw.Text('*** KITCHEN COPY ***', style: boldMonoStyle),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfRow(String label, String value, pw.TextStyle style) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.Text(value, style: style),
      ],
    );
  }

  @override
  Future<KotPrintResult> printKot(KotTicketData ticket) async {
    final receiptText = buildFormattedReceiptText(ticket);
    final escPosBytes = buildEscPosBytes(ticket);

    // Mode 1: Direct Network ESC/POS Thermal Printer (TCP Socket)
    if (_config.mode == KotPrintMode.networkEscPos && _config.hasNetworkTarget) {
      final target = '${_config.host.trim()}:${_config.port}';
      try {
        final socket = await Socket.connect(
          _config.host.trim(),
          _config.port,
          timeout: const Duration(seconds: 3),
        );
        socket.add(escPosBytes);
        await socket.flush();
        await socket.close();

        return KotPrintResult(
          status: KotPrintStatus.printed,
          message: 'KOT sent to thermal printer ($target).',
          formattedReceiptText: receiptText,
          printedAt: DateTime.now(),
          escPosByteCount: escPosBytes.length,
          printerTarget: target,
        );
      } catch (err) {
        debugPrint('Network ESC/POS printer unreachable ($target): $err');
        return KotPrintResult(
          status: KotPrintStatus.fallbackPreview,
          message:
              'Thermal printer at $target not reachable. Ready for PDF / thermal preview.',
          formattedReceiptText: receiptText,
          printedAt: DateTime.now(),
          escPosByteCount: escPosBytes.length,
          printerTarget: target,
        );
      }
    }

    // Mode 2: Automatic direct system printer or graceful thermal PDF fallback
    try {
      final info = await Printing.info();
      if (info.canListPrinters) {
        final printers = await Printing.listPrinters();
        final defaultPrinter = printers.where((p) => p.isDefault).firstOrNull ??
            printers.where((p) => p.isAvailable).firstOrNull;
        if (defaultPrinter != null && info.directPrint) {
          final pdfBytes = await buildThermalPdfBytes(ticket);
          final didPrint = await Printing.directPrintPdf(
            printer: defaultPrinter,
            name: 'KOT_${ticket.orderResponse.displayReference}',
            onLayout: (_) async => pdfBytes,
          );
          if (didPrint) {
            return KotPrintResult(
              status: KotPrintStatus.printed,
              message: 'KOT auto-printed on ${defaultPrinter.name}.',
              formattedReceiptText: receiptText,
              printedAt: DateTime.now(),
              escPosByteCount: escPosBytes.length,
              printerTarget: defaultPrinter.name,
            );
          }
        }
      }

      if (info.canPrint) {
        final pdfBytes = await buildThermalPdfBytes(ticket);
        final didLayout = await Printing.layoutPdf(
          name: 'KOT_${ticket.orderResponse.displayReference}',
          format: PdfPageFormat.roll80,
          onLayout: (_) async => pdfBytes,
        );
        return KotPrintResult(
          status: didLayout
              ? KotPrintStatus.printed
              : KotPrintStatus.fallbackPreview,
          message: didLayout
              ? 'KOT sent to system print queue (80mm thermal PDF).'
              : 'System print dialog closed. KOT receipt preview is ready to reprint.',
          formattedReceiptText: receiptText,
          printedAt: DateTime.now(),
          escPosByteCount: escPosBytes.length,
          printerTarget: 'System Print Spooler',
        );
      }

      return KotPrintResult(
        status: KotPrintStatus.fallbackPreview,
        message:
            'No physical printer connected. Generated ${escPosBytes.length}-byte ESC/POS & 80mm thermal preview.',
        formattedReceiptText: receiptText,
        printedAt: DateTime.now(),
        escPosByteCount: escPosBytes.length,
        printerTarget: 'Preview Fallback',
      );
    } on MissingPluginException {
      return KotPrintResult(
        status: KotPrintStatus.fallbackPreview,
        message:
            'No physical printer connected in this environment. Generated 80mm KOT receipt preview.',
        formattedReceiptText: receiptText,
        printedAt: DateTime.now(),
        escPosByteCount: escPosBytes.length,
        printerTarget: 'Preview Fallback',
      );
    } catch (err) {
      debugPrint('Auto-print fallback: $err');
      return KotPrintResult(
        status: KotPrintStatus.fallbackPreview,
        message:
            'Printer unavailable (${err.toString()}). KOT receipt preview is ready for reprint.',
        formattedReceiptText: receiptText,
        printedAt: DateTime.now(),
        escPosByteCount: escPosBytes.length,
        printerTarget: 'Preview Fallback',
      );
    }
  }

  @override
  Future<KotPrintResult> openSystemPrintDialog(KotTicketData ticket) async {
    final receiptText = buildFormattedReceiptText(ticket);
    final escPosBytes = buildEscPosBytes(ticket);
    try {
      final pdfBytes = await buildThermalPdfBytes(ticket);
      final didPrint = await Printing.layoutPdf(
        name: 'KOT_${ticket.orderResponse.displayReference}',
        format: PdfPageFormat.roll80,
        onLayout: (_) async => pdfBytes,
      );
      return KotPrintResult(
        status:
            didPrint ? KotPrintStatus.printed : KotPrintStatus.fallbackPreview,
        message: didPrint
            ? 'KOT sent to printer successfully.'
            : 'Print dialog dismissed. You can reprint anytime.',
        formattedReceiptText: receiptText,
        printedAt: DateTime.now(),
        escPosByteCount: escPosBytes.length,
        printerTarget: 'System Print Dialog',
      );
    } catch (err) {
      return KotPrintResult(
        status: KotPrintStatus.fallbackPreview,
        message: 'Could not open system print dialog: $err',
        formattedReceiptText: receiptText,
        printedAt: DateTime.now(),
        escPosByteCount: escPosBytes.length,
        printerTarget: 'Preview Fallback',
      );
    }
  }
}
