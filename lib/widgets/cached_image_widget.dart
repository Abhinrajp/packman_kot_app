import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:packman_kot_app/app/app_theme.dart';
import 'package:shimmer/shimmer.dart';

class CachedImageWidget extends StatelessWidget {
  const CachedImageWidget({
    super.key,
    required this.imageUrl,
    required this.screenHeight,
    this.screenWidth = double.infinity,
    this.fit = BoxFit.cover,
    this.shape = BoxShape.rectangle,
    this.borderRadius,
    this.fallbackIcon = Icons.restaurant_menu_rounded,
    this.fallbackBackgroundColor,
    this.fallbackIconColor,
  });

  final String? imageUrl;
  final double screenHeight;
  final double screenWidth;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final IconData fallbackIcon;
  final Color? fallbackBackgroundColor;
  final Color? fallbackIconColor;

  @override
  Widget build(BuildContext context) {
    final cleanedUrl = imageUrl?.trim() ?? '';
    final isValidUrl =
        cleanedUrl.startsWith('http://') || cleanedUrl.startsWith('https://');

    if (!isValidUrl) {
      return _buildFallback();
    }

    return SizedBox(
      height: screenHeight,
      width: screenWidth,
      child: ClipRRect(
        borderRadius: shape == BoxShape.circle
            ? BorderRadius.circular(screenHeight)
            : (borderRadius ?? BorderRadius.circular(12)),
        child: CachedNetworkImage(
          memCacheHeight: 300,
          memCacheWidth: 300,
          imageUrl: cleanedUrl,
          fit: fit,
          placeholder: (context, url) => Shimmer.fromColors(
            baseColor: const Color(0xFFEDE6DC),
            highlightColor: const Color(0xFFF8F4EE),
            child: Container(
              height: screenHeight,
              width: screenWidth,
              color: Colors.white,
            ),
          ),
          errorWidget: (context, url, error) => _buildFallback(),
          fadeInDuration: const Duration(milliseconds: 250),
          fadeOutDuration: const Duration(milliseconds: 100),
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Container(
      width: screenWidth,
      height: screenHeight,
      decoration: BoxDecoration(
        shape: shape,
        color: fallbackBackgroundColor ?? AppColors.primaryLight,
        borderRadius: shape == BoxShape.circle
            ? null
            : (borderRadius ?? BorderRadius.circular(12)),
      ),
      child: Icon(
        fallbackIcon,
        color: fallbackIconColor ?? AppColors.primary,
        size: (screenHeight * 0.42).clamp(20, 42),
      ),
    );
  }
}
