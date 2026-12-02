import 'package:flutter/material.dart';
import 'package:packman_kot_app/app/app_theme.dart';

class CustomText extends StatelessWidget {
  const CustomText({
    super.key,
    required this.text,
    this.fontWeight = FontWeight.normal,
    this.color = AppColors.textPrimary,
    this.fontSize = 14,
    this.maxline,
    this.textalign = TextAlign.start,
    this.textStyle,
    this.fontFamily,
  });

  final String text;
  final FontWeight fontWeight;
  final Color color;
  final double fontSize;
  final int? maxline;
  final TextAlign textalign;
  final TextStyle? textStyle;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textalign,
      maxLines: maxline,
      overflow: maxline == null ? TextOverflow.visible : TextOverflow.ellipsis,
      style: textStyle ??
          TextStyle(
            fontSize: fontSize,
            fontWeight: fontWeight,
            color: color,
            fontFamily: fontFamily ?? 'Inter',
          ),
    );
  }
}
