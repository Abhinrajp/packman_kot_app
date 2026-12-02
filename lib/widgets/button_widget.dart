import 'package:flutter/material.dart';
import 'package:packman_kot_app/app/app_theme.dart';

class ButtonWidget extends StatelessWidget {
  const ButtonWidget({
    super.key,
    required this.onTap,
    required this.buttonName,
    this.isLoading = false,
    this.isEnabled = true,
    this.icon = Icons.arrow_forward_rounded,
    this.fullWidth = false,
    this.backgroundColor,
  });

  final VoidCallback? onTap;
  final String buttonName;
  final bool isLoading;
  final bool isEnabled;
  final IconData? icon;
  final bool fullWidth;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final disabled = !isEnabled || isLoading || onTap == null;
    final bgColor = backgroundColor ?? AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: disabled ? AppColors.border : bgColor,
            gradient: disabled || backgroundColor != null
                ? null
                : const LinearGradient(
                    colors: [
                      AppColors.primary,
                      Color(0xFFD95B2B),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: bgColor.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Text(
                buttonName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: disabled ? AppColors.textSecondary : Colors.white,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      letterSpacing: 0.4,
                    ),
              ),
              if (!isLoading && icon != null) ...[
                const SizedBox(width: 8),
                Icon(
                  icon,
                  color: disabled ? AppColors.textSecondary : Colors.white,
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
