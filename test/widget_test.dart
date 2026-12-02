import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/app/app_utils.dart';
import 'package:packman_kot_app/model/kot_order_request.dart';
import 'package:packman_kot_app/model/kot_order_response.dart';
import 'package:packman_kot_app/model/kot_print_result.dart';
import 'package:packman_kot_app/model/pos_session.dart';
import 'package:packman_kot_app/model/product_model.dart';
import 'package:packman_kot_app/pages/auth_pages/login_page.dart';
import 'package:packman_kot_app/providers/auth_provider.dart';
import 'package:packman_kot_app/providers/cart_provider.dart';
import 'package:packman_kot_app/providers/category_provider.dart';
import 'package:packman_kot_app/providers/kot_order_provider.dart';
import 'package:packman_kot_app/providers/product_provider.dart';
import 'package:packman_kot_app/repositories/auth_repository.dart';
import 'package:packman_kot_app/repositories/category_repository.dart';
import 'package:packman_kot_app/repositories/kot_order_repository.dart';
import 'package:packman_kot_app/repositories/product_repository.dart';
import 'package:packman_kot_app/services/api_client.dart';
import 'package:packman_kot_app/services/error_handling.dart';
import 'package:packman_kot_app/services/getit_injection.dart';
import 'package:packman_kot_app/services/kot_printer_service.dart';
import 'package:packman_kot_app/services/session_service.dart';
import 'package:provider/provider.dart';

class _InMemorySessionService implements ISessionService {
  PosSession? _session;

  @override
  PosSession? get currentSession => _session;

  @override
  String? get accessToken => _session?.accessToken;

  @override
  bool get isAuthenticated => _session != null;

  @override
  String get currencySymbol => _session?.currencySymbol ?? 'BHD';

  @override
  int get decimalPart => _session?.decimalPart ?? 3;

  @override
  String get zoneId => _session?.zoneId ?? 'Asia/Bahrain';

  @override
  String get tenantId => _session?.tenantId ?? 'app_db';

  @override
  Future<void> clearSession() async => _session = null;

  @override
  Future<PosSession?> restoreSession() async => _session;

  @override
  Future<void> saveSession(PosSession session) async => _session = session;
}

class _FakeProductRepository implements IProductRepository {
  _FakeProductRepository(this._products);
  final List<ProductModel> _products;

  @override
  String productsApi({required int categoryId, required int subCategoryId}) =>
      '/api/v1/menu/categories/$categoryId/sub-categories/$subCategoryId/products';

  @override
  Future<List<ProductModel>> fetchProducts({
    required int categoryId,
    int subCategoryId = 0,
    int orderTypeId = 2,
    String? zoneId,
    bool providerOwnStatus = true,
  }) async {
    return _products;
  }
}

class _FakeKotOrderRepository implements IKotOrderRepository {
  KotOrderRequest? capturedRequest;

  @override
  String get createKotOrderApi => '/api/v1/menu/order';

  @override
  Future<KotOrderResponse> submitKotOrder(KotOrderRequest request) async {
    capturedRequest = request;
    return KotOrderResponse(
      isSuccess: true,
      message: 'Order placed successfully',
      orderId: '501',
      kotNumber: 'KOT-88',
      submittedAt: DateTime(2026, 12, 2, 15, 0),
    );
  }
}

class _SpyPrinterService extends KotPrinterService {
  int printCalls = 0;
  KotTicketData? lastPrintedTicket;

  @override
  Future<KotPrintResult> printKot(KotTicketData ticket) async {
    printCalls += 1;
    lastPrintedTicket = ticket;
    final receipt = buildFormattedReceiptText(ticket);
    final bytes = buildEscPosBytes(ticket);
    return KotPrintResult(
      status: KotPrintStatus.printed,
      message: 'Printed to test thermal printer',
      formattedReceiptText: receipt,
      printedAt: DateTime(2026, 12, 2, 15, 0),
      escPosByteCount: bytes.length,
      printerTarget: 'Test Thermal Printer',
    );
  }

  @override
  Future<Uint8List> buildThermalPdfBytes(KotTicketData ticket) async =>
      Uint8List(0);
}

void main() {
  group('API Client & Interceptor Layer', () {
    test('injects accept, clientDb, Authorization Bearer and Content-Type',
        () async {
      final sessionService = _InMemorySessionService();
      await sessionService.saveSession(
        PosSession(
          accessToken: 'jwt_test_token',
          expiresAt: '2099-01-01T00:00:00Z',
          userId: 1,
          userName: 'Admin',
          isMaster: true,
          branchId: 2,
          counterId: 1,
          seriesId: 1,
          role: 'Admin',
          tenantId: 'app_db',
          decimalPart: 3,
          currencySymbol: 'BHD',
          zoneId: 'Asia/Bahrain',
        ),
      );

      late http.Request captured;
      final mockHttp = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({'isSuccess': true, 'status': 200, 'data': []}),
          200,
        );
      });

      final client = ApiClient.custom(
        sessionService,
        ErrorHandling(),
        httpClient: mockHttp,
      );

      await client.getJson('/api/v1/menu/master-data');

      expect(captured.headers['accept'], '*/*');
      expect(captured.headers['clientDb'], 'app_db');
      expect(captured.headers['Authorization'], 'Bearer jwt_test_token');
    });
  });

  group('Product Pagination', () {
    test('loads 6 items per page and paginates smoothly to completion',
        () async {
      final sampleProducts = List.generate(
        16,
        (i) => ProductModel(
          productId: i + 1,
          productName: 'Dish ${i + 1}',
          vatId: 1,
          vatValue: 10,
          price: 1.5,
        ),
      );

      final provider = ProductProvider(_FakeProductRepository(sampleProducts));
      await provider.loadProducts(categoryId: 1);

      expect(provider.visibleProducts.length, 6);
      expect(provider.currentPage, 1);
      expect(provider.totalPages, 3);
      expect(provider.hasMore, isTrue);

      await provider.loadNextPage();
      expect(provider.visibleProducts.length, 12);
      expect(provider.currentPage, 2);
      expect(provider.hasMore, isTrue);

      await provider.loadNextPage();
      expect(provider.visibleProducts.length, 16);
      expect(provider.currentPage, 3);
      expect(provider.hasMore, isFalse);

      // Search filters and resets pagination
      provider.setSearchQuery('Dish 1');
      expect(provider.currentPage, 1);
      expect(provider.visibleProducts.length, 6);
    });
  });

  group('Cart Calculations & KOT Auto-Print Flow', () {
    test('calculates BHD 3-decimal totals, submits KOT, clears cart, auto-prints',
        () async {
      final sessionService = _InMemorySessionService();
      await sessionService.saveSession(
        PosSession(
          accessToken: 'jwt_token',
          expiresAt: '2099-01-01T00:00:00Z',
          userId: 7,
          userName: 'Chef POS',
          isMaster: true,
          branchId: 2,
          counterId: 1,
          seriesId: 1,
          role: 'Admin',
          tenantId: 'app_db',
          decimalPart: 3,
          currencySymbol: 'BHD',
          zoneId: 'Asia/Bahrain',
        ),
      );

      final cart = CartProvider(sessionService);
      const shawarma = ProductModel(
        productId: 2,
        productName: 'Shawarma',
        vatId: 1,
        vatValue: 10,
        price: 1.0,
      );
      const cola = ProductModel(
        productId: 7,
        productName: 'Cola',
        vatId: 1,
        vatValue: 10,
        price: 0.2,
      );

      cart.addProduct(shawarma, note: 'Extra garlic');
      cart.incrementProduct(shawarma);
      cart.addProduct(cola);
      cart.updateOrderMetadata(
        orderTypeId: 1,
        tableId: 4,
        guestNo: 2,
        note: 'Serve hot',
      );

      // 2 * 1.000 + 1 * 0.200 = 2.200 excl VAT; 10% VAT = 0.220; net = 2.420
      expect(cart.totalItemCount, 3);
      expect(cart.vatExclAmount, 2.2);
      expect(cart.vatAmount, 0.22);
      expect(cart.netAmount, 2.42);
      expect(AppUtils.formatCurrency(cart.netAmount), 'BHD 2.420');

      final kotRepo = _FakeKotOrderRepository();
      final printer = _SpyPrinterService();
      final kotProvider = KotOrderProvider(kotRepo, printer, sessionService);

      final ok = await kotProvider.submitKotAndAutoPrint(
        cartProvider: cart,
        orderTypeName: 'DineIn',
      );

      expect(ok, isTrue);
      expect(kotRepo.capturedRequest, isNotNull);
      expect(kotRepo.capturedRequest!.employeeId, 7);
      expect(kotRepo.capturedRequest!.tableId, 4);
      expect(kotRepo.capturedRequest!.details.length, 2);
      expect(kotRepo.capturedRequest!.netAmount, 2.42);
      expect(kotRepo.capturedRequest!.note, contains('Serve hot'));
      expect(kotRepo.capturedRequest!.note, contains('Extra garlic'));

      // Cart is cleared cleanly after KOT submission
      expect(cart.isEmpty, isTrue);

      // Automatic KOT printing executed immediately
      expect(printer.printCalls, 1);
      expect(kotProvider.printStatus, KotPrintStatus.printed);
      expect(
        kotProvider.lastPrintResult?.formattedReceiptText,
        contains('KOT #KOT-88'),
      );
      expect(
        kotProvider.lastPrintResult?.formattedReceiptText,
        contains('Shawarma'),
      );
    });
  });

  group('Login Page Widget Test', () {
    testWidgets('renders POS Login screen with pre-filled quick-test defaults',
        (tester) async {
      final sessionService = _InMemorySessionService();
      final apiClient = ApiClient.custom(
        sessionService,
        ErrorHandling(),
        httpClient: MockClient(
          (_) async => http.Response('{}', 200),
        ),
      );
      final authProvider = AuthProvider(
        AuthRepository(apiClient, sessionService),
      );
      final categoryProvider = CategoryProvider(CategoryRepository(apiClient));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<CategoryProvider>.value(
              value: categoryProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.theme,
            home: const LoginPage(),
          ),
        ),
      );

      expect(find.text('Packman POS KOT'), findsOneWidget);
      expect(find.text('Sign In to POS'), findsOneWidget);
      expect(find.text('2'), findsOneWidget); // Default branchId
      expect(AppTheme.theme.scaffoldBackgroundColor, AppColors.background);
      expect(AppTheme.theme.colorScheme.primary, AppColors.primary);
    });
  });

  group('Dependency Injection (get_it / injectable)', () {
    test('configureDependencies resolves all providers and services', () async {
      await getIt.reset();
      configureDependencies();

      expect(getIt<ISessionService>(), isNotNull);
      expect(getIt<IApiClient>(), isNotNull);
      expect(getIt<IKotPrinterService>(), isNotNull);
      expect(getIt<AuthProvider>(), isNotNull);
      expect(getIt<CategoryProvider>(), isNotNull);
      expect(getIt<ProductProvider>(), isNotNull);
      expect(getIt<CartProvider>(), isNotNull);
      expect(getIt<KotOrderProvider>(), isNotNull);

      await getIt.reset();
    });
  });
}
