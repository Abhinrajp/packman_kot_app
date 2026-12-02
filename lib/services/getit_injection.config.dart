// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../providers/auth_provider.dart' as _i773;
import '../providers/cart_provider.dart' as _i38;
import '../providers/category_provider.dart' as _i102;
import '../providers/kot_order_provider.dart' as _i163;
import '../providers/product_provider.dart' as _i828;
import '../repositories/auth_repository.dart' as _i1002;
import '../repositories/category_repository.dart' as _i38;
import '../repositories/kot_order_repository.dart' as _i974;
import '../repositories/product_repository.dart' as _i400;
import 'api_client.dart' as _i1013;
import 'error_handling.dart' as _i787;
import 'kot_printer_service.dart' as _i454;
import 'session_service.dart' as _i302;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i787.IErrorHandling>(() => _i787.ErrorHandling());
    gh.lazySingleton<_i454.IKotPrinterService>(() => _i454.KotPrinterService());
    gh.lazySingleton<_i302.ISessionService>(() => _i302.SessionService());
    gh.lazySingleton<_i1013.IApiClient>(
      () => _i1013.ApiClient(
        gh<_i302.ISessionService>(),
        gh<_i787.IErrorHandling>(),
      ),
    );
    gh.lazySingleton<_i1002.IAuthRepository>(
      () => _i1002.AuthRepository(
        gh<_i1013.IApiClient>(),
        gh<_i302.ISessionService>(),
      ),
    );
    gh.lazySingleton<_i38.CartProvider>(
      () => _i38.CartProvider(gh<_i302.ISessionService>()),
    );
    gh.lazySingleton<_i974.IKotOrderRepository>(
      () => _i974.KotOrderRepository(gh<_i1013.IApiClient>()),
    );
    gh.lazySingleton<_i38.ICategoryRepository>(
      () => _i38.CategoryRepository(gh<_i1013.IApiClient>()),
    );
    gh.lazySingleton<_i163.KotOrderProvider>(
      () => _i163.KotOrderProvider(
        gh<_i974.IKotOrderRepository>(),
        gh<_i454.IKotPrinterService>(),
        gh<_i302.ISessionService>(),
      ),
    );
    gh.lazySingleton<_i400.IProductRepository>(
      () => _i400.ProductRepository(
        gh<_i1013.IApiClient>(),
        gh<_i302.ISessionService>(),
      ),
    );
    gh.lazySingleton<_i773.AuthProvider>(
      () => _i773.AuthProvider(gh<_i1002.IAuthRepository>()),
    );
    gh.lazySingleton<_i828.ProductProvider>(
      () => _i828.ProductProvider(gh<_i400.IProductRepository>()),
    );
    gh.lazySingleton<_i102.CategoryProvider>(
      () => _i102.CategoryProvider(gh<_i38.ICategoryRepository>()),
    );
    return this;
  }
}
