import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:packman_kot_app/constants.dart';

class AppUtils {
  static double roundToDecimals(
    double value, [
    int decimals = DEFAULT_DECIMAL_PLACES,
  ]) {
    final factor = pow(10, decimals).toDouble();
    return (value * factor).roundToDouble() / factor;
  }

  static String formatAmount(
    double amount, {
    int decimals = DEFAULT_DECIMAL_PLACES,
  }) {
    return roundToDecimals(amount, decimals).toStringAsFixed(decimals);
  }

  static String formatCurrency(
    double amount, {
    String symbol = DEFAULT_CURRENCY_SYMBOL,
    int decimals = DEFAULT_DECIMAL_PLACES,
  }) {
    return '$symbol ${formatAmount(amount, decimals: decimals)}';
  }

  static String formatVoucherDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String formatDisplayDateTime(DateTime date) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  static String formatReceiptTime(DateTime date) {
    return DateFormat('dd/MM/yyyy HH:mm:ss').format(date);
  }

  static Color parseColorCode(
    String? colorCode, {
    Color fallback = PRIMARY_COLOR,
  }) {
    if (colorCode == null || colorCode.trim().isEmpty) {
      return fallback;
    }
    final normalized = colorCode.trim().toLowerCase();
    switch (normalized) {
      case 'red':
        return const Color(0xFFC84B24);
      case 'blue':
        return const Color(0xFF2F5D8C);
      case 'green':
        return const Color(0xFF1F7A4C);
      case 'orange':
      case 'amber':
      case 'yellow':
        return const Color(0xFFE08E1B);
      case 'purple':
        return const Color(0xFF6B3FA0);
      case 'brown':
        return const Color(0xFF6D4C41);
    }

    var hex = normalized.replaceAll('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    if (hex.length == 8) {
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) {
        return Color(parsed);
      }
    }
    return fallback;
  }

  static double parseDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  static int parseInt(dynamic value, [int fallback = 0]) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }
}
