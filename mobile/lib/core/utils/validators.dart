class Validators {
  /// Validates international CEMAC phone numbers (+237 for Cameroon, +241 Gabon, +242 Congo, etc.)
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final cleaned = value.replaceAll(RegExp(r'[\s-]'), '');
    final phoneRegex = RegExp(r'^\+(237|241|242|235|236|240)[0-9]{8,9}$');
    if (!phoneRegex.hasMatch(cleaned)) {
      return 'Enter a valid CEMAC phone number (e.g. +237 600000001)';
    }
    return null;
  }

  /// Validates that user is at least 18 years old
  static String? validateDateOfBirth(DateTime? dob) {
    if (dob == null) {
      return 'Date of birth is required';
    }
    final today = DateTime.now();
    int age = today.year - dob.year;
    final monthDiff = today.month - dob.month;
    if (monthDiff < 0 || (monthDiff == 0 && today.day < dob.day)) {
      age--;
    }
    if (age < 18) {
      return 'You must be at least 18 years old to trade';
    }
    return null;
  }

  /// Password validation (minimum 6 characters)
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Required text field validation
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Email validation (optional or valid format)
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Email is optional in EXS
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates order quantity against instrument lot size
  static String? validateLotSize(int quantity, int lotSize) {
    if (quantity <= 0) {
      return 'Quantity must be greater than 0';
    }
    if (quantity % lotSize != 0) {
      return 'Quantity must be a multiple of lot size ($lotSize)';
    }
    return null;
  }
}
