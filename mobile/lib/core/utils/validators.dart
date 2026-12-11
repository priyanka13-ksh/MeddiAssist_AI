/// Shared form validation helpers for authentication and user input screens.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  static final RegExp _nameAllowedRegex = RegExp(r"^[a-zA-Z\s.\-']+$");
  static final RegExp _hasLetterRegex = RegExp(r'[a-zA-Z]');
  static final RegExp _hasUpperRegex = RegExp(r'[A-Z]');
  static final RegExp _hasLowerRegex = RegExp(r'[a-z]');
  static final RegExp _hasDigitRegex = RegExp(r'[0-9]');
  static final RegExp _hasSpecialRegex =
      RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\]~`]''');

  /// Validates a user's full name for registration and profile forms.
  static String? name(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (trimmed.length > 50) {
      return 'Name must be 50 characters or fewer';
    }
    if (!_nameAllowedRegex.hasMatch(trimmed) || !_hasLetterRegex.hasMatch(trimmed)) {
      return 'Enter a valid name using letters only';
    }
    return null;
  }

  /// Validates an email address format.
  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email address is required';
    }
    if (trimmed.contains(' ')) {
      return 'Email address cannot contain spaces';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email (e.g. name@example.com)';
    }
    return null;
  }

  /// Validates password input on the login screen.
  /// Keeps minimum 6 characters so existing accounts remain compatible.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.trim().isEmpty) {
      return 'Password cannot be only spaces';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Validates strong password rules for new user registration.
  static String? registerPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.contains(' ')) {
      return 'Password cannot contain spaces';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!_hasUpperRegex.hasMatch(value)) {
      return 'Include at least one uppercase letter (A-Z)';
    }
    if (!_hasLowerRegex.hasMatch(value)) {
      return 'Include at least one lowercase letter (a-z)';
    }
    if (!_hasDigitRegex.hasMatch(value)) {
      return 'Include at least one number (0-9)';
    }
    if (!_hasSpecialRegex.hasMatch(value)) {
      return 'Include at least one special character (!@#\$%^&*)';
    }
    return null;
  }

  /// Validates that confirmation matches the password field.
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Evaluates individual password criteria for live UI feedback.
  static PasswordChecks evaluatePassword(String value) {
    return PasswordChecks(
      hasMinLength: value.length >= 8,
      hasUpperAndLower:
          _hasUpperRegex.hasMatch(value) && _hasLowerRegex.hasMatch(value),
      hasDigit: _hasDigitRegex.hasMatch(value),
      hasSpecialChar: _hasSpecialRegex.hasMatch(value),
      hasNoSpaces: !value.contains(' '),
    );
  }
}

/// Breakdown of password strength rules for registration UI feedback.
class PasswordChecks {
  final bool hasMinLength;
  final bool hasUpperAndLower;
  final bool hasDigit;
  final bool hasSpecialChar;
  final bool hasNoSpaces;

  const PasswordChecks({
    required this.hasMinLength,
    required this.hasUpperAndLower,
    required this.hasDigit,
    required this.hasSpecialChar,
    required this.hasNoSpaces,
  });

  bool get allMet =>
      hasMinLength &&
      hasUpperAndLower &&
      hasDigit &&
      hasSpecialChar &&
      hasNoSpaces;
}
