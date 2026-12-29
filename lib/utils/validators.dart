import 'package:flutter/services.dart';

class SkyoreValidators {
  static final nameRe = RegExp(r'^[A-Za-z]+(?:\s+[A-Za-z]+)*$');
  static final usernameRe = RegExp(r'^[A-Za-z]+$');
  static final passwordAlnumRe = RegExp(r'^[\x21-\x7E]+$');
  static final strictAlnumRe = RegExp(r'^[A-Za-z0-9]+$');
  static final emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final phoneRe = RegExp(r'^\d{10,15}$');

  static String? validateName(String? value, {String label = 'Name'}) {
    final v = (value ?? '').trim();
    if (v.isEmpty || !nameRe.hasMatch(v)) {
      return '$label must contain alphabets only (no numbers)';
    }
    return null;
  }

  static String? validateRequiredText(String? value, String label) {
    if ((value ?? '').trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? validateEmail(String? value, {bool required = true}) {
    final v = (value ?? '').trim();
    if (v.isEmpty && !required) return null;
    if (!emailRe.hasMatch(v)) {
      return 'Enter a valid email (e.g. name@example.com)';
    }
    return null;
  }

  static String? validateEmailOrUsername(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email';
    if (v.contains('@')) {
      if (!emailRe.hasMatch(v)) {
        return 'Enter a valid email (e.g. you@example.com)';
      }
      return null;
    }
    if (!usernameRe.hasMatch(v)) {
      return 'Username must contain alphabets only (no numbers or symbols)';
    }
    return null;
  }

  static String? validatePassword(
    String? value, {
    int minLength = 8,
    String label = 'Password',
    bool allowAt = false,
  }) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter ${label.toLowerCase()}';
    if (!passwordAlnumRe.hasMatch(v)) {
      return allowAt
          ? '$label must contain letters, numbers, or @ only'
          : '$label must contain letters and numbers only';
    }
    if (v.length < minLength) {
      return 'Minimum $minLength characters required';
    }
    return null;
  }

  static String? validatePhone(String? value, {bool required = true}) {
    final v = (value ?? '').trim();
    if (v.isEmpty && !required) return null;
    if (!phoneRe.hasMatch(v)) {
      return 'Enter numbers only (10–15 digits)';
    }
    return null;
  }

  static String? validateAccessCode(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your access code';
    if (v.length < 4) return 'Enter a valid access code';
    return null;
  }

  /// Input formatters matching js/validators.js live guards.
  static List<TextInputFormatter> alphaOnlyFormatters() => [
        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z\s]')),
      ];

  static List<TextInputFormatter> digitsOnlyFormatters({int maxLen = 15}) => [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maxLen),
      ];

  static List<TextInputFormatter> noSpaceFormatters() => [
        FilteringTextInputFormatter.deny(RegExp(r'\s')),
      ];

  static List<TextInputFormatter> accessCodeFormatters() => [
        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]')),
      ];

  static List<TextInputFormatter> alphanumericPasswordFormatters({
    int maxLen = 32,
    bool allowAt = false,
  }) =>
      [
        FilteringTextInputFormatter.allow(
          allowAt ? RegExp(r'[A-Za-z0-9@]') : RegExp(r'[A-Za-z0-9]'),
        ),
        LengthLimitingTextInputFormatter(maxLen),
      ];
}
