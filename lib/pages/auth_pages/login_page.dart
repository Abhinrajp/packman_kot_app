import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:packman_kot_app/app/app_routes.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/providers/auth_provider.dart';
import 'package:packman_kot_app/providers/category_provider.dart';
import 'package:packman_kot_app/services/validation_services.dart';
import 'package:packman_kot_app/widgets/button_widget.dart';
import 'package:packman_kot_app/widgets/input_field.dart';
import 'package:provider/provider.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _branchController = TextEditingController(
    text: DEFAULT_BRANCH_ID.toString(),
  );
  final TextEditingController _counterController = TextEditingController(
    text: DEFAULT_COUNTER_ID.toString(),
  );
  final TextEditingController _seriesController = TextEditingController(
    text: DEFAULT_SERIES_ID.toString(),
  );
  final TextEditingController _passwordController = TextEditingController(
    text: DEFAULT_PASSWORD,
  );
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _branchController.dispose();
    _counterController.dispose();
    _seriesController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillQuickTestDefaults() {
    setState(() {
      _branchController.text = DEFAULT_BRANCH_ID.toString();
      _counterController.text = DEFAULT_COUNTER_ID.toString();
      _seriesController.text = DEFAULT_SERIES_ID.toString();
      _passwordController.text = DEFAULT_PASSWORD;
    });
    context.read<AuthProvider>().clearError();
  }

  Future<void> _handleLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authProvider = context.read<AuthProvider>();
    final categoryProvider = context.read<CategoryProvider>();

    final success = await authProvider.posLogin(
      branchId: int.parse(_branchController.text.trim()),
      counterId: int.parse(_counterController.text.trim()),
      seriesId: int.parse(_seriesController.text.trim()),
      password: _passwordController.text.trim(),
    );

    if (!mounted) return;
    if (success) {
      categoryProvider.reset();
      context.go(AppRoutes.CATEGORY_LIST_PAGE);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Brand Header
                      Center(
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.secondary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(
                                  alpha: 0.25,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.local_dining_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Packman POS KOT',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      // Text(
                      //   'Sign in with your POS terminal credentials',
                      //   textAlign: TextAlign.center,
                      //   style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      //     color: AppColors.textSecondary,
                      //   ),
                      // ),
                      const SizedBox(height: 22),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Row(
                                //   children: [
                                //     Container(
                                //       padding: const EdgeInsets.symmetric(
                                //         horizontal: 10,
                                //         vertical: 5,
                                //       ),
                                //       decoration: BoxDecoration(
                                //         color: AppColors.secondaryLight,
                                //         borderRadius: BorderRadius.circular(20),
                                //       ),
                                //       child: const Row(
                                //         mainAxisSize: MainAxisSize.min,
                                //         children: [
                                //           Icon(
                                //             Icons.dns_outlined,
                                //             size: 14,
                                //             color: AppColors.secondary,
                                //           ),
                                //           SizedBox(width: 5),
                                //           Text(
                                //             'DB: $CLIENT_DB',
                                //             style: TextStyle(
                                //               fontSize: 12,
                                //               fontWeight: FontWeight.w600,
                                //               color: AppColors.textPrimary,
                                //             ),
                                //           ),
                                //         ],
                                //       ),
                                //     ),
                                //     const Spacer(),
                                //     TextButton.icon(
                                //       onPressed: _fillQuickTestDefaults,
                                //       icon: const Icon(
                                //         Icons.restart_alt_rounded,
                                //         size: 16,
                                //       ),
                                //       label: const Text(
                                //         'Defaults',
                                //         style: TextStyle(fontSize: 12),
                                //       ),
                                //     ),
                                //   ],
                                // ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CustomTextField(
                                        labelText: 'Branch ID',
                                        text: 'e.g. 2',
                                        iconData: Icons.storefront_outlined,
                                        controller: _branchController,
                                        keyboardType: TextInputType.number,
                                        validator: (v) =>
                                            ValidationAuth.validatePositiveInt(
                                              v,
                                              'Branch ID',
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: CustomTextField(
                                        labelText: 'Counter ID',
                                        text: 'e.g. 1',
                                        iconData: Icons.point_of_sale_outlined,
                                        controller: _counterController,
                                        keyboardType: TextInputType.number,
                                        validator: (v) =>
                                            ValidationAuth.validatePositiveInt(
                                              v,
                                              'Counter ID',
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                CustomTextField(
                                  labelText: 'Series ID',
                                  text: 'e.g. 1',
                                  iconData: Icons.confirmation_number_outlined,
                                  controller: _seriesController,
                                  keyboardType: TextInputType.number,
                                  validator: (v) =>
                                      ValidationAuth.validatePositiveInt(
                                        v,
                                        'Series ID',
                                      ),
                                ),
                                CustomTextField(
                                  labelText: 'POS Password / PIN',
                                  text: 'Enter password',
                                  iconData: Icons.lock_outline_rounded,
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  validator: ValidationAuth.validatePassword,
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: AppColors.textSecondary,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                ),
                                if (auth.errorMessage != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.errorLight,
                                      borderRadius: BorderRadius.circular(10),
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
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            auth.errorMessage!,
                                            style: const TextStyle(
                                              color: AppColors.error,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                ButtonWidget(
                                  buttonName: auth.loading
                                      ? 'Signing In...'
                                      : 'Sign In to POS',
                                  isLoading: auth.loading,
                                  fullWidth: true,
                                  icon: Icons.login_rounded,
                                  onTap: _handleLogin,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Text(
                      //   'Endpoint: $BASE_URL',
                      //   textAlign: TextAlign.center,
                      //   style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      //         fontSize: 11,
                      //         color: AppColors.textSecondary,
                      //       ),
                      // ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
