import 'package:flutter/material.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/model/kot_print_result.dart';
import 'package:packman_kot_app/providers/kot_order_provider.dart';
import 'package:packman_kot_app/services/validation_services.dart';
import 'package:provider/provider.dart';

Future<void> showKotSuccessAndPrintDialog(
  BuildContext context, {
  required VoidCallback onNewOrder,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return Consumer<KotOrderProvider>(
        builder: (context, kotProvider, _) {
          final response = kotProvider.lastOrderResponse;
          final printResult = kotProvider.lastPrintResult;
          final printStatus = kotProvider.printStatus;

          final statusColor = switch (printStatus) {
            KotPrintStatus.printed => AppColors.success,
            KotPrintStatus.printing => AppColors.secondary,
            KotPrintStatus.failed => AppColors.error,
            _ => AppColors.secondary,
          };

          final statusBg = switch (printStatus) {
            KotPrintStatus.printed => AppColors.successLight,
            KotPrintStatus.printing => AppColors.secondaryLight,
            KotPrintStatus.failed => AppColors.errorLight,
            _ => AppColors.secondaryLight,
          };

          final statusIcon = switch (printStatus) {
            KotPrintStatus.printed => Icons.print_rounded,
            KotPrintStatus.printing => Icons.hourglass_top_rounded,
            KotPrintStatus.failed => Icons.print_disabled_rounded,
            _ => Icons.receipt_long_rounded,
          };

          return Dialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: AppColors.successLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KOT Submitted!',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: AppColors.success),
                              ),
                              Text(
                                response?.displayReference ?? 'KOT Confirmed',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (response != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              response.message,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                if (response.orderId != null)
                                  Text(
                                    'Order ID: ${response.orderId}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                if (response.kotNumber != null)
                                  Text(
                                    'KOT #: ${response.kotNumber}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                if (response.voucherNo != null)
                                  Text(
                                    'Voucher: ${response.voucherNo}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (printStatus == KotPrintStatus.printing)
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.secondary,
                                ),
                              ),
                            )
                          else
                            Icon(statusIcon, color: statusColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  switch (printStatus) {
                                    KotPrintStatus.printing =>
                                      'Auto-Printing KOT...',
                                    KotPrintStatus.printed =>
                                      'KOT Printed Automatically',
                                    KotPrintStatus.fallbackPreview =>
                                      'Thermal Preview Ready (Fallback)',
                                    KotPrintStatus.failed => 'Print Failed',
                                    KotPrintStatus.idle => 'Preparing Print...',
                                  },
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  printResult?.message ??
                                      'Dispatching kitchen ticket to configured printer...',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (printResult != null &&
                        printResult.formattedReceiptText.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        '80mm Thermal KOT Copy',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 220),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFDF9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            printResult.formattedReceiptText,
                            style: const TextStyle(
                              fontFamily: 'RobotoMono',
                              fontSize: 11,
                              height: 1.35,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: printStatus == KotPrintStatus.printing
                                ? null
                                : () => kotProvider.reprintLastKot(),
                            icon: const Icon(Icons.print_outlined, size: 18),
                            label: const Text('Reprint'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: printStatus == KotPrintStatus.printing
                                ? null
                                : () => kotProvider.openSystemPrintForLastKot(),
                            icon: const Icon(
                              Icons.picture_as_pdf_outlined,
                              size: 18,
                            ),
                            label: const Text('PDF Print'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        onNewOrder();
                      },
                      icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                      label: const Text('Start New Order'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showPrinterSettingsDialog(BuildContext context) async {
  final kotProvider = context.read<KotOrderProvider>();
  final current = kotProvider.printerConfig;
  final hostController = TextEditingController(text: current.host);
  final portController = TextEditingController(text: current.port.toString());
  var selectedMode = current.mode;
  var autoPrint = current.autoPrintOnSuccess;
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.border),
            ),
            title: const Row(
              children: [
                Icon(Icons.print_rounded, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Printer Setup'),
              ],
            ),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Auto-print after KOT success',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      activeThumbColor: AppColors.primary,
                      value: autoPrint,
                      onChanged: (v) => setState(() => autoPrint = v),
                    ),
                    // const Divider(),
                    // const SizedBox(height: 8),
                    // const Text(
                    //   'Printer Output Mode',
                    //   style: TextStyle(
                    //     fontSize: 12,
                    //     fontWeight: FontWeight.w600,
                    //     color: AppColors.textSecondary,
                    //   ),
                    // ),
                    // const SizedBox(height: 8),
                    // SegmentedButton<KotPrintMode>(
                    //   segments: const [
                    //     ButtonSegment(
                    //       value: KotPrintMode.systemPdfThermal,
                    //       label: Text('System / PDF'),
                    //       icon: Icon(Icons.picture_as_pdf_outlined, size: 16),
                    //     ),
                    //     ButtonSegment(
                    //       value: KotPrintMode.networkEscPos,
                    //       label: Text('ESC/POS LAN'),
                    //       icon: Icon(Icons.lan_outlined, size: 16),
                    //     ),
                    //   ],
                    //   selected: {selectedMode},
                    //   onSelectionChanged: (values) {
                    //     setState(() => selectedMode = values.first);
                    //   },
                    // ),
                    // if (selectedMode == KotPrintMode.networkEscPos) ...[
                    //   const SizedBox(height: 14),
                    //   TextFormField(
                    //     controller: hostController,
                    //     decoration: const InputDecoration(
                    //       labelText: 'Thermal Printer IP',
                    //       hintText: '192.168.1.100',
                    //       prefixIcon: Icon(Icons.router_outlined),
                    //     ),
                    //     validator: (v) {
                    //       if (selectedMode == KotPrintMode.networkEscPos &&
                    //           (v == null || v.trim().isEmpty)) {
                    //         return 'Enter thermal printer IP address';
                    //       }
                    //       return null;
                    //     },
                    //   ),
                    //   const SizedBox(height: 10),
                    //   TextFormField(
                    //     controller: portController,
                    //     keyboardType: TextInputType.number,
                    //     decoration: const InputDecoration(
                    //       labelText: 'ESC/POS Port',
                    //       hintText: '9100',
                    //       prefixIcon: Icon(Icons.numbers_rounded),
                    //     ),
                    //     validator: ValidationAuth.validatePrinterPort,
                    //   ),
                  ],
                  // ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    kotProvider.updatePrinterConfig(
                      PrinterConfig(
                        mode: selectedMode,
                        host: hostController.text.trim(),
                        port: int.tryParse(portController.text.trim()) ?? 9100,
                        autoPrintOnSuccess: autoPrint,
                      ),
                    );
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('KOT printer configuration saved.'),
                      ),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );
}
