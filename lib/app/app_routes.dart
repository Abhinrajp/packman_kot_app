// ignore_for_file: constant_identifier_names

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/model/category_model.dart';
import 'package:packman_kot_app/pages/auth_pages/login_page.dart';
import 'package:packman_kot_app/pages/cart/review_cart_page.dart';
import 'package:packman_kot_app/pages/categories/category_list_page.dart';
import 'package:packman_kot_app/pages/products/product_list_page.dart';
import 'package:packman_kot_app/pages/splash_page.dart';

class AppRoutes {
  static const String SPLASH_PAGE = '/';
  static const String LOGIN_PAGE = '/login-page';
  static const String CATEGORY_LIST_PAGE = '/category-list-page';
  static const String PRODUCT_LIST_PAGE = '/product-list-page';
  static const String REVIEW_CART_PAGE = '/review-cart-page';

  static final GoRouter router = GoRouter(
    debugLogDiagnostics: false,
    initialLocation: SPLASH_PAGE,
    routes: [
      GoRoute(
        path: SPLASH_PAGE,
        builder: (context, state) => const SplashPage(),
        redirect: (context, state) {
          SystemChrome.setSystemUIOverlayStyle(
            const SystemUiOverlayStyle(
              statusBarColor: AppColors.surface,
              statusBarIconBrightness: Brightness.dark,
            ),
          );
          return null;
        },
      ),
      GoRoute(
        path: LOGIN_PAGE,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: CATEGORY_LIST_PAGE,
        builder: (context, state) => const CategoryListPage(),
      ),
      GoRoute(
        path: PRODUCT_LIST_PAGE,
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>?;
          final category = data?['category'] as MenuCategory? ??
              const MenuCategory(categoryId: 1, categoryName: 'General');
          final orderTypeId =
              data?['orderTypeId'] as int? ?? DEFAULT_ORDER_TYPE_ID;
          return ProductListPage(
            category: category,
            orderTypeId: orderTypeId,
          );
        },
      ),
      GoRoute(
        path: REVIEW_CART_PAGE,
        builder: (context, state) => const ReviewCartPage(),
      ),
    ],
  );
}
