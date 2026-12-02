import 'package:packman_kot_app/providers/auth_provider.dart';
import 'package:packman_kot_app/providers/cart_provider.dart';
import 'package:packman_kot_app/providers/category_provider.dart';
import 'package:packman_kot_app/providers/kot_order_provider.dart';
import 'package:packman_kot_app/providers/product_provider.dart';
import 'package:packman_kot_app/services/getit_injection.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

final List<SingleChildWidget> providers = [
  ChangeNotifierProvider<AuthProvider>(
    create: (_) => getIt<AuthProvider>(),
    lazy: true,
  ),
  ChangeNotifierProvider<CategoryProvider>(
    create: (_) => getIt<CategoryProvider>(),
  ),
  ChangeNotifierProvider<ProductProvider>(
    create: (_) => getIt<ProductProvider>(),
  ),
  ChangeNotifierProvider<CartProvider>(
    create: (_) => getIt<CartProvider>(),
  ),
  ChangeNotifierProvider<KotOrderProvider>(
    create: (_) => getIt<KotOrderProvider>(),
  ),
];
