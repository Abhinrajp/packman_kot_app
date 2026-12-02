class ValidationAuth {
  static String? validatePositiveInt(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter $fieldLabel';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return '$fieldLabel must be a positive number';
    }
    return null;
  }

  static String? validateNonNegativeInt(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return '$fieldLabel must be 0 or higher';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter POS password / PIN';
    }
    return null;
  }

  static String? validateNonNegativeDouble(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return '$fieldLabel must be a valid non-negative number';
    }
    return null;
  }

  static String? validatePrinterPort(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter port (e.g. 9100)';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 1 || parsed > 65535) {
      return 'Port must be between 1 and 65535';
    }
    return null;
  }
}
