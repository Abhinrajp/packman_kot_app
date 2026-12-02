// ignore_for_file: constant_identifier_names

import 'package:flutter/material.dart';

const String BASE_URL = 'http://103.209.220.154:8028';
const String CLIENT_DB = 'app_db';
const String DEFAULT_ZONE_ID = 'Asia/Bahrain';
const String DEFAULT_CURRENCY_SYMBOL = 'BHD';
const int DEFAULT_DECIMAL_PLACES = 3;
const int DEFAULT_ORDER_TYPE_ID = 2;
const int DEFAULT_SUB_CATEGORY_ID = 0;
const int DEFAULT_PAGE_SIZE = 6;

// Quick-test POS defaults
const int DEFAULT_BRANCH_ID = 2;
const int DEFAULT_COUNTER_ID = 1;
const int DEFAULT_SERIES_ID = 1;
const String DEFAULT_PASSWORD = '1';

// Hive box names
const String POS_SESSION_BOX = 'pos_session_box';
const String PRINTER_CONFIG_BOX = 'printer_config_box';

// Restaurant Color Theme
const Color PRIMARY_COLOR = Color(0xFFC84B24); // Terracotta / Spiced Copper
const Color SECONDARY_COLOR = Color(0xFFE08E1B); // Saffron / Warm Amber
const Color BACKGROUND_COLOR = Color(0xFFFAF7F2); // Warm Cream
const Color SURFACE_COLOR = Color(0xFFFFFFFF); // Card Surface
const Color BORDER_COLOR = Color(0xFFEAE2D6); // Warm Sand Border
const Color TEXT_PRIMARY_COLOR = Color(0xFF1E1A17); // Espresso Charcoal
const Color TEXT_SECONDARY_COLOR = Color(0xFF6B625B); // Warm Muted Brown
const Color SUCCESS_COLOR = Color(0xFF1F7A4C); // Herb Green
const Color ERROR_COLOR = Color(0xFFC62828); // Chili Red

const List<Color> CATEGORY_ACCENT_PALETTE = [
  Color(0xFFC84B24),
  Color(0xFFE08E1B),
  Color(0xFF1F7A4C),
  Color(0xFF8C3B2B),
  Color(0xFFB5651D),
  Color(0xFF5D4037),
  Color(0xFF2E6F63),
];
