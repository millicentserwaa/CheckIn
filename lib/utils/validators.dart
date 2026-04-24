class Validators {
  /// Validates a name field.
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your name';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (value.trim().length > 100) {
      return 'Name must be less than 100 characters';
    }
    final nameRegex = RegExp(r"^[a-zA-ZÀ-ÿ\s'\-]+$");
    if (!nameRegex.hasMatch(value.trim())) {
      return 'Name can only contain letters, hyphens, or apostrophes';
    }
    return null;
  }

  /// Validates an international phone number.
  /// Strips +, spaces, hyphens, parentheses before checking.
  /// Must be 10-15 digits after stripping.
  /// Ghana numbers: must start with 233 followed by valid network prefix.
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a phone number';
    }

    // Strip +, spaces, hyphens, parentheses
    final digits = value.replaceAll(RegExp(r'[\+\s\-\(\)]'), '');

    // Must be all digits
    if (!RegExp(r'^\d+$').hasMatch(digits)) {
      return 'Phone number can only contain digits, +, spaces, or hyphens';
    }

    // Must be 10-15 digits
    if (digits.length < 10 || digits.length > 15) {
      return 'Please enter a valid phone number';
    }

    // Cannot be all the same digit
    if (RegExp(r'^(\d)\1+$').hasMatch(digits)) {
      return 'Please enter a valid phone number';
    }

    // Ghana-specific validation: starts with 233
    if (digits.startsWith('233')) {
      return _validateGhanaNumber(digits);
    }

    // General international: first digit must not be 0
    if (digits[0] == '0') {
      return 'International numbers must start with a country code\ne.g. +233 24 123 4567';
    }

    return null;
  }

  /// Ghana: 233 + 2-digit network prefix + 7 digits
  static String? _validateGhanaNumber(String digits) {
    if (digits.length != 12) {
      return 'Ghana numbers must be 12 digits\ne.g. +233 24 123 4567 → 233241234567';
    }

    final prefix = digits.substring(3, 5);
    const validPrefixes = {
      '20',
      '23',
      '24',
      '25',
      '26',
      '27',
      '28',
      '29',
      '50',
      '53',
      '54',
      '55',
      '56',
      '57',
      '59',
      '30',
    };

    if (!validPrefixes.contains(prefix)) {
      return 'This does not look like a valid Ghana number.\nGhana numbers start with 233 followed by 20-29, 50-59.';
    }

    return null;
  }
}
