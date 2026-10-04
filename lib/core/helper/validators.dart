// lib/core/helper/validators.dart
class Validators {
  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your full name.';
    if (v.length < 2) return 'Name must be at least 2 characters.';
    return null;
  }

  static String? email(String? value) {
    final v = value ?? '';
    if (v.trim().isEmpty) return 'Enter your work email.';
    if (RegExp(r'\s').hasMatch(v)) return "Email can't contain spaces.";
    final valid = RegExp(
      r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
    ).hasMatch(v);
    if (!valid) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password.';
    if (v.length < 8) return 'Password must be at least 8 characters.';
    return null;
  }

  static String? requiredSelection(
    String? value, {
    String message = 'Select your department.',
  }) {
    if (value == null || value.isEmpty) return message;
    return null;
  }
}
