import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:packman_kot_app/app/app_routes.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/model/cart_item.dart';
import 'package:packman_kot_app/model/category_model.dart';
import 'package:packman_kot_app/model/kot_print_result.dart';
import 'package:packman_kot_app/providers/cart_provider.dart';
import 'package:packman_kot_app/providers/category_provider.dart';
import 'package:packman_kot_app/providers/kot_order_provider.dart';
import 'package:packman_kot_app/widgets/app_bar_widget.dart';
import 'package:packman_kot_app/widgets/button_widget.dart';
import 'package:packman_kot_app/widgets/cached_image_widget.dart';
import 'package:packman_kot_app/widgets/kot_receipt_preview_sheet.dart';
import 'package:provider/provider.dart';

class ReviewCartPage extends StatefulWidget {
  const ReviewCartPage({super.key});

  @override
  State<ReviewCartPage> createState() => _ReviewCartPageState();
}

class _ReviewCartPageState extends State<ReviewCartPage> {
  late final TextEditingController _tableController;
  late final TextEditingController _guestController;
  late final TextEditingController _customerNameController;
  late final TextEditingController _vehicleNoController;
  late final TextEditingController _contactController;
  late final TextEditingController _noteController;
  late final TextEditingController _discPerController;
  late final TextEditingController _serviceChargeController;
  late final TextEditingController _deliveryChargeController;

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartProvider>();
    _tableController = TextEditingController(
      text: cart.tableId > 0 ? cart.tableId.toString() : '',
    );
    _guestController = TextEditingController(text: cart.guestNo.toString());
    _customerNameController = TextEditingController(
      text: cart.vehicleCustomerName,
    );
    _vehicleNoController = TextEditingController(text: cart.vehicleNo);
    _contactController = TextEditingController(text: cart.contactNo);
    _noteController = TextEditingController(text: cart.note);
    _discPerController = TextEditingController(
      text: cart.orderDiscPer > 0 ? cart.orderDiscPer.toString() : '',
    );
    _serviceChargeController = TextEditingController(
      text: cart.orderServiceCharge > 0
          ? cart.orderServiceCharge.toString()
          : '',
    );
    _deliveryChargeController = TextEditingController(
      text: cart.deliveryCharge > 0 ? cart.deliveryCharge.toString() : '',
    );
  }

  @override
  void dispose() {
    _tableController.dispose();
    _guestController.dispose();
    _customerNameController.dispose();
    _vehicleNoController.dispose();
    _contactController.dispose();
    _noteController.dispose();
    _discPerController.dispose();
    _serviceChargeController.dispose();
    _deliveryChargeController.dispose();
    super.dispose();
  }

  void _syncMetadataToCart() {
    final cart = context.read<CartProvider>();
    cart.updateOrderMetadata(
      tableId: int.tryParse(_tableController.text.trim()) ?? 0,
      guestNo: int.tryParse(_guestController.text.trim()) ?? 1,
      vehicleCustomerName: _customerNameController.text.trim(),
      vehicleNo: _vehicleNoController.text.trim(),
      contactNo: _contactController.text.trim(),
      note: _noteController.text.trim(),
      orderDiscPer: (double.tryParse(_discPerController.text.trim()) ?? 0)
          .clamp(0, 100),
      orderServiceCharge:
          (double.tryParse(_serviceChargeController.text.trim()) ?? 0).clamp(
            0,
            100000,
          ),
      deliveryCharge:
          (double.tryParse(_deliveryChargeController.text.trim()) ?? 0).clamp(
            0,
            100000,
          ),
    );
  }

  Future<void> _editItemNote(CartItem item) async {
    final controller = TextEditingController(text: item.note);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Item Note • ${item.product.productName}'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Kitchen preparation instructions...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (updated != null && mounted) {
      context.read<CartProvider>().updateItemNote(
        item.product.productId,
        updated,
      );
    }
  }

  Future<void> _handleSubmitKot() async {
    _syncMetadataToCart();
    final cart = context.read<CartProvider>();
    final categoryProvider = context.read<CategoryProvider>();
    final kotProvider = context.read<KotOrderProvider>();

    if (cart.isEmpty || kotProvider.isSubmitting) return;

    final orderTypes = categoryProvider.orderTypes;
    final matchedOrderType = orderTypes
        .where((t) => t.orderTypeId == cart.orderTypeId)
        .firstOrNull;
    final orderTypeName =
        matchedOrderType?.orderType ?? categoryProvider.selectedOrderTypeName;

    final success = await kotProvider.submitKotAndAutoPrint(
      cartProvider: cart,
      orderTypeName: orderTypeName,
    );
    log('the kot submit response is $success');
    if (!mounted) return;
    if (success) {
      await showKotSuccessAndPrintDialog(
        context,
        onNewOrder: () {
          if (mounted) {
            context.go(AppRoutes.CATEGORY_LIST_PAGE);
          }
        },
      );
    } else if (kotProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(kotProvider.errorMessage!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderTypes = context.watch<CategoryProvider>().orderTypes;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Review KOT Cart',
        subtitle: 'Confirm items & dispatch to kitchen',
        showBack: true,
        showCartAction: false,
        extraActions: [
          IconButton(
            tooltip: 'KOT Printer Setup',
            onPressed: () => showPrinterSettingsDialog(context),
            icon: const Icon(
              Icons.print_outlined,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      body: Consumer2<CartProvider, KotOrderProvider>(
        builder: (context, cart, kotProvider, _) {
          if (cart.isEmpty) {
            return _buildEmptyCart(context, kotProvider);
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Printer status strip
                          _buildPrinterBanner(context, kotProvider),
                          const SizedBox(height: 14),
                          // Itemized Cart Lines
                          _buildSectionHeader(
                            context,
                            title: 'Order Items (${cart.totalItemCount})',
                            trailing: TextButton.icon(
                              onPressed: kotProvider.isSubmitting
                                  ? null
                                  : cart.clearCart,
                              icon: const Icon(
                                Icons.delete_sweep_outlined,
                                size: 18,
                                color: AppColors.error,
                              ),
                              label: const Text(
                                'Clear All',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...cart.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CartLineCard(
                                item: item,
                                currencySymbol: cart.currencySymbol,
                                decimalPart: cart.decimalPart,
                                onDecrement: () => cart.decrementProduct(
                                  item.product.productId,
                                ),
                                onIncrement: () =>
                                    cart.incrementProduct(item.product),
                                onRemove: () =>
                                    cart.removeProduct(item.product.productId),
                                onEditNote: () => _editItemNote(item),
                                onToggleComplimentary: () =>
                                    cart.toggleItemComplimentary(
                                      item.product.productId,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Order Metadata Section
                          _buildOrderMetadataCard(context, cart, orderTypes),
                          const SizedBox(height: 14),
                          // Pricing Breakdown Section
                          _buildPricingBreakdownCard(context, cart),
                          if (kotProvider.errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.errorLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.error.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      kotProvider.errorMessage!,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Fixed Bottom Submit KOT Bar
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Net Payable',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    AppUtils.formatCurrency(
                                      cart.netAmount,
                                      symbol: cart.currencySymbol,
                                      decimals: cart.decimalPart,
                                    ),
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ButtonWidget(
                                buttonName: kotProvider.isSubmitting
                                    ? 'Submitting KOT...'
                                    : 'Submit KOT',
                                isLoading: kotProvider.isSubmitting,
                                isEnabled:
                                    !kotProvider.isSubmitting && !cart.isEmpty,
                                icon: Icons.send_rounded,
                                fullWidth: true,
                                onTap: _handleSubmitKot,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPrinterBanner(
    BuildContext context,
    KotOrderProvider kotProvider,
  ) {
    final cfg = kotProvider.printerConfig;
    final targetLabel =
        cfg.mode == KotPrintMode.networkEscPos && cfg.hasNetworkTarget
        ? 'ESC/POS LAN (${cfg.host}:${cfg.port})'
        : 'System / 80mm Thermal PDF';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.print_rounded, color: AppColors.secondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cfg.autoPrintOnSuccess
                      ? 'Auto-Print KOT Enabled'
                      : 'Auto-Print KOT Paused',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  targetLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => showPrinterSettingsDialog(context),
            child: const Text('Configure'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }

  Widget _buildOrderMetadataCard(
    BuildContext context,
    CartProvider cart,
    List<OrderTypeModel> orderTypes,
  ) {
    final effectiveOrderTypes = orderTypes.isNotEmpty
        ? orderTypes
        : const [
            OrderTypeModel(orderTypeId: 1, orderType: 'DineIn'),
            OrderTypeModel(orderTypeId: 2, orderType: 'TakeOut'),
            OrderTypeModel(orderTypeId: 3, orderType: 'DriveThru'),
            OrderTypeModel(orderTypeId: 4, orderType: 'Delivery'),
          ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order Details & Kitchen Info',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Order Type',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: effectiveOrderTypes.map((ot) {
                final isSelected = ot.orderTypeId == cart.orderTypeId;
                return ChoiceChip(
                  label: Text(ot.orderType),
                  selected: isSelected,
                  onSelected: (_) {
                    cart.setOrderTypeId(ot.orderTypeId);
                    context.read<CategoryProvider>().selectOrderType(
                      ot.orderTypeId,
                    );
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tableController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Table No (Optional)',
                      prefixIcon: Icon(
                        Icons.table_restaurant_outlined,
                        size: 19,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _guestController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Guests',
                      prefixIcon: Icon(Icons.groups_outlined, size: 19),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customerNameController,
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Customer Name',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _vehicleNoController,
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Vehicle No',
                      prefixIcon: Icon(Icons.directions_car_outlined, size: 19),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contactController,
              keyboardType: TextInputType.phone,
              onChanged: (_) => _syncMetadataToCart(),
              decoration: const InputDecoration(
                labelText: 'Contact Number (Optional)',
                prefixIcon: Icon(Icons.phone_outlined, size: 19),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _discPerController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Discount %',
                      hintText: '0',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _serviceChargeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Service Chg',
                      hintText: '0.000',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _deliveryChargeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _syncMetadataToCart(),
                    decoration: const InputDecoration(
                      labelText: 'Delivery Chg',
                      hintText: '0.000',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              maxLines: 2,
              onChanged: (_) => _syncMetadataToCart(),
              decoration: const InputDecoration(
                labelText: 'Kitchen / Order Note',
                hintText: 'Special preparation or serving instructions...',
                prefixIcon: Icon(Icons.note_alt_outlined, size: 19),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingBreakdownCard(BuildContext context, CartProvider cart) {
    final sym = cart.currencySymbol;
    final dec = cart.decimalPart;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pricing Breakdown ($sym)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            _PriceRow(
              label: 'Subtotal (Excl. VAT)',
              value: AppUtils.formatCurrency(
                cart.vatExclAmount,
                symbol: sym,
                decimals: dec,
              ),
            ),
            if (cart.totalDiscountAmount > 0)
              _PriceRow(
                label: 'Discount',
                value:
                    '-${AppUtils.formatCurrency(cart.totalDiscountAmount, symbol: sym, decimals: dec)}',
                valueColor: AppColors.success,
              ),
            if (cart.serviceChargeTotal > 0)
              _PriceRow(
                label: 'Service Charge',
                value: AppUtils.formatCurrency(
                  cart.serviceChargeTotal,
                  symbol: sym,
                  decimals: dec,
                ),
              ),
            if (cart.deliveryCharge > 0)
              _PriceRow(
                label: 'Delivery Charge',
                value: AppUtils.formatCurrency(
                  cart.deliveryCharge,
                  symbol: sym,
                  decimals: dec,
                ),
              ),
            _PriceRow(
              label: 'VAT',
              value: AppUtils.formatCurrency(
                cart.vatAmount,
                symbol: sym,
                decimals: dec,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(),
            ),
            _PriceRow(
              label: 'Net Total',
              value: AppUtils.formatCurrency(
                cart.netAmount,
                symbol: sym,
                decimals: dec,
              ),
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, KotOrderProvider kotProvider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 46,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your KOT Cart is Empty',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Browse categories and add menu items to place a kitchen order.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.go(AppRoutes.CATEGORY_LIST_PAGE),
              icon: const Icon(Icons.restaurant_menu_rounded),
              label: const Text('Browse Categories'),
            ),
            if (kotProvider.lastOrderResponse != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => showKotSuccessAndPrintDialog(
                  context,
                  onNewOrder: () => context.go(AppRoutes.CATEGORY_LIST_PAGE),
                ),
                icon: const Icon(Icons.receipt_long_rounded),
                label: Text(
                  'View Last Receipt (${kotProvider.lastOrderResponse!.displayReference})',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({
    required this.item,
    required this.currencySymbol,
    required this.decimalPart,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
    required this.onEditNote,
    required this.onToggleComplimentary,
  });

  final CartItem item;
  final String currencySymbol;
  final int decimalPart;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;
  final VoidCallback onEditNote;
  final VoidCallback onToggleComplimentary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CachedImageWidget(
                  imageUrl: item.product.imageUrl,
                  screenHeight: 58,
                  screenWidth: 58,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.productName,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${AppUtils.formatCurrency(item.unitPrice, symbol: currencySymbol, decimals: decimalPart)} × ${item.qty}  •  VAT ${item.product.vatValue.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove item',
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                InkWell(
                  onTap: onEditNote,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.edit_note_rounded,
                          size: 15,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.note.isNotEmpty ? item.note : 'Add Note',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: onToggleComplimentary,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: item.complimentaryStatus
                          ? AppColors.successLight
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: item.complimentaryStatus
                            ? AppColors.success
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      item.complimentaryStatus ? 'Complimentary ✓' : 'Comp.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: item.complimentaryStatus
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: onDecrement,
                        child: const SizedBox(
                          width: 30,
                          height: 32,
                          child: Icon(
                            Icons.remove_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${item.qty}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: onIncrement,
                        child: const SizedBox(
                          width: 30,
                          height: 32,
                          child: Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  AppUtils.formatCurrency(
                    item.netAmount,
                    symbol: currencySymbol,
                    decimals: decimalPart,
                  ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.isTotal = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isTotal;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: isTotal ? 'Poppins' : 'Inter',
              fontSize: isTotal ? 16 : 13.5,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
              color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: isTotal ? 'Poppins' : 'Inter',
              fontSize: isTotal ? 17 : 13.5,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
              color:
                  valueColor ??
                  (isTotal ? AppColors.primary : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
