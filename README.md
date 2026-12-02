# Packman Restaurant KOT Ordering App

A Flutter Restaurant KOT (Kitchen Order Ticket) POS ordering application mirroring the architecture, folder layout, routing (`go_router`), state management (`provider`), networking/interceptor layer, and Dependency Injection (`get_it` + `injectable`) conventions of `the_learnyn_app`.

## End-to-End Ordering Flow

```text
Splash -> POS Login -> Category List -> Paginated Product List -> Add to Cart -> Review Cart -> Submit KOT -> Success Confirmation -> Auto-Print KOT
```

## Project Structure (`lib/`)

- `app/` — `AppRoutes` (`go_router`), `AppTheme` & `AppColors` (Restaurant Theme), `AppUtils` (BHD 3-decimal formatting, dates, color parsing)
- `model/` — `PosSession` (Hive persisted), `ApiResponse`, `MasterDataModel`/`MenuCategory`/`OrderTypeModel`, `ProductModel`, `CartItem`, `KotOrderRequest`/`KotOrderDetailItem`/`KotOrderModifierItem`, `KotOrderResponse`, `KotPrintResult`/`PrinterConfig`
- `pages/` — `SplashPage`, `auth_pages/LoginPage`, `categories/CategoryListPage`, `products/ProductListPage`, `cart/ReviewCartPage`
- `providers/` — `AuthProvider`, `CategoryProvider`, `ProductProvider` (pagination), `CartProvider` (persistent cart & BHD VAT calculations), `KotOrderProvider` (submission + auto-print), `providers.dart` (`MultiProvider` registry via `getIt`)
- `repositories/` — `IAuthRepository`, `ICategoryRepository`, `IProductRepository`, `IKotOrderRepository` (`@LazySingleton`)
- `services/` — `getit_injection.dart` + generated `getit_injection.config.dart`, `ApiClient` (with `AuthHeaderInterceptor` & `LoggingInterceptor`), `SessionService`, `KotPrinterService` (ESC/POS TCP LAN + 80mm thermal PDF fallback), `ErrorHandling`, `ValidationAuth`
- `widgets/` — `CustomAppBar`, `ButtonWidget`, `CustomTextField`, `CustomText`, `CachedImageWidget`, `CartBottomBar`, `showKotSuccessAndPrintDialog`, `showPrinterSettingsDialog`

## Quick Start

```bash
flutter pub get
dart run build_runner build
flutter test
flutter run
```

### Default Test POS Credentials (Pre-filled on Login Screen)
- **Branch ID:** `2`
- **Counter ID:** `1`
- **Series ID:** `1`
- **Password:** `1`
- **Base URL:** `http://103.209.220.154:8028` (`clientDb: app_db`)
