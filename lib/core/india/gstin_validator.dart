import 'gst_state_codes.dart';

/// Validates Indian 15-character GSTIN format and mod-36 checksum.
class GstinValidator {
  GstinValidator._();

  static final RegExp _formatRegex = RegExp(
    r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
  );

  static const String _charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  /// Returns `null` if [gstin] is valid, or a user-friendly error message.
  static String? validate(String? gstin, {bool allowEmpty = true}) {
    final value = (gstin ?? '').trim().toUpperCase();
    if (value.isEmpty) {
      return allowEmpty ? null : 'GSTIN is required';
    }
    if (value.length != 15) {
      return 'GSTIN must be 15 characters';
    }
    if (!_formatRegex.hasMatch(value)) {
      return 'Invalid GSTIN format';
    }
    if (GstStateCodes.stateCodeFromGstin(value) == null) {
      return 'Unknown GST state code';
    }
    if (!hasValidChecksum(value)) {
      return 'Invalid GSTIN checksum';
    }
    return null;
  }

  /// Verifies the 15th check-digit character using the official mod-36 algorithm.
  static bool hasValidChecksum(String gstin) {
    final value = gstin.trim().toUpperCase();
    if (value.length != 15) return false;

    int sum = 0;
    for (int i = 0; i < 14; i++) {
      final codePoint = _charset.indexOf(value[i]);
      if (codePoint == -1) return false;

      final factor = (i % 2 == 0) ? 1 : 2;
      final product = codePoint * factor;
      final quotient = product ~/ 36;
      final remainder = product % 36;
      sum += quotient + remainder;
    }

    final checkCodePoint = (36 - (sum % 36)) % 36;
    return value[14] == _charset[checkCodePoint];
  }
}
