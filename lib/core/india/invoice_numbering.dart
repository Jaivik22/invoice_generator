import '../calculation/invoice_calculator.dart';

/// Generates Indian financial-year (Apr–Mar) sequential invoice numbers.
///
/// Example: `INV/2026-27/0001`, `BOS/2026-27/0001`, `QUO/2026-27/0001`.
class InvoiceNumbering {
  InvoiceNumbering._();

  /// Returns the Indian financial year string for [date] (e.g. `2026-27`).
  static String financialYear(DateTime date) {
    final startYear = date.month >= 4 ? date.year : date.year - 1;
    final endYearShort = (startYear + 1) % 100;
    return '$startYear-${endYearShort.toString().padLeft(2, '0')}';
  }

  /// Default prefix for each [DocumentType].
  static String defaultPrefix(DocumentType type) {
    switch (type) {
      case DocumentType.taxInvoice:
        return 'INV';
      case DocumentType.billOfSupply:
        return 'BOS';
      case DocumentType.quotation:
        return 'QUO';
    }
  }

  /// Formats a sequential number within the legal 16-character GST limit.
  static String format({
    required DocumentType type,
    required int sequenceNumber,
    DateTime? date,
    String? customPrefix,
    int padWidth = 4,
  }) {
    final fy = financialYear(date ?? DateTime.now());
    final prefix = (customPrefix?.trim().isNotEmpty == true)
        ? customPrefix!.trim().toUpperCase()
        : defaultPrefix(type);
    final seq = sequenceNumber.toString().padLeft(padWidth, '0');
    return '$prefix/$fy/$seq';
  }
}
