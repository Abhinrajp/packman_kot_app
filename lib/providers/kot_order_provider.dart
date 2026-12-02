import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/model/cart_item.dart';
import 'package:packman_kot_app/model/kot_order_response.dart';
import 'package:packman_kot_app/model/kot_print_result.dart';
import 'package:packman_kot_app/providers/cart_provider.dart';
import 'package:packman_kot_app/repositories/kot_order_repository.dart';
import 'package:packman_kot_app/services/kot_printer_service.dart';
import 'package:packman_kot_app/services/session_service.dart';

@lazySingleton
class KotOrderProvider extends ChangeNotifier {
  KotOrderProvider(
    this.kotOrderRepository,
    this.printerService,
    this.sessionService,
  );

  final IKotOrderRepository kotOrderRepository;
  final IKotPrinterService printerService;
  final ISessionService sessionService;

  bool isSubmitting = false;
  String? errorMessage;
  KotOrderResponse? lastOrderResponse;
  KotTicketData? lastTicketData;
  KotPrintStatus printStatus = KotPrintStatus.idle;
  KotPrintResult? lastPrintResult;

  PrinterConfig get printerConfig => printerService.config;

  Future<bool> submitKotAndAutoPrint({
    required CartProvider cartProvider,
    required String orderTypeName,
  }) async {
    if (isSubmitting || cartProvider.isEmpty) return false;

    try {
      isSubmitting = true;
      errorMessage = null;
      printStatus = KotPrintStatus.idle;
      lastPrintResult = null;
      notifyListeners();

      final request = cartProvider.buildKotOrderRequest();
      debugPrint(
        'KOT Order Request Payload ==> ${jsonEncode(request.toJson())}',
      );
      final itemsSnapshot = List<CartItem>.from(cartProvider.items);

      final response = await kotOrderRepository.submitKotOrder(request);
      lastOrderResponse = response;

      final ticket = KotTicketData(
        orderResponse: response,
        orderRequest: request,
        items: itemsSnapshot,
        orderTypeName: orderTypeName,
        session: sessionService.currentSession,
        currencySymbol: sessionService.currencySymbol,
        decimalPart: sessionService.decimalPart,
      );
      lastTicketData = ticket;

      // Clear cart cleanly once the KOT order is accepted by the server
      cartProvider.clearCart();
      isSubmitting = false;
      notifyListeners();

      // Automatically trigger KOT printing immediately after success
      if (printerConfig.autoPrintOnSuccess) {
        await _printTicket(ticket);
      } else {
        final previewText = printerService.buildFormattedReceiptText(ticket);
        lastPrintResult = KotPrintResult(
          status: KotPrintStatus.fallbackPreview,
          message: 'Auto-print disabled. Tap Reprint KOT to print manually.',
          formattedReceiptText: previewText,
          printedAt: DateTime.now(),
        );
        printStatus = KotPrintStatus.fallbackPreview;
        notifyListeners();
      }

      return true;
    } catch (err) {
      errorMessage = err.toString().replaceFirst('Exception: ', '');
      isSubmitting = false;
      notifyListeners();
      debugPrint('ERROR submitting KOT order ==> $err');
      return false;
    }
  }

  Future<void> _printTicket(KotTicketData ticket) async {
    printStatus = KotPrintStatus.printing;
    notifyListeners();

    final result = await printerService.printKot(ticket);
    lastPrintResult = result;
    printStatus = result.status;
    notifyListeners();
  }

  Future<void> reprintLastKot() async {
    final ticket = lastTicketData;
    if (ticket == null) return;
    await _printTicket(ticket);
  }

  Future<void> openSystemPrintForLastKot() async {
    final ticket = lastTicketData;
    if (ticket == null) return;
    printStatus = KotPrintStatus.printing;
    notifyListeners();

    final result = await printerService.openSystemPrintDialog(ticket);
    lastPrintResult = result;
    printStatus = result.status;
    notifyListeners();
  }

  void updatePrinterConfig(PrinterConfig config) {
    printerService.updateConfig(config);
    notifyListeners();
  }

  void clearError() {
    if (errorMessage != null) {
      errorMessage = null;
      notifyListeners();
    }
  }
}
