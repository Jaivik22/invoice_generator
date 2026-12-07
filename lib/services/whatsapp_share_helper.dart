import '../core/india/indian_number_format.dart';

/// Builds clean WhatsApp / system share messages for Indian invoices.
class WhatsAppShareHelper {
  WhatsAppShareHelper._();

  static String buildInvoiceMessage({
    required String businessName,
    required String customerName,
    required String invoiceNumber,
    required int grandTotalPaise,
    String? upiId,
    bool includeFreeFooter = false,
  }) {
    final amount = IndianNumberFormat.formatPaise(grandTotalPaise);
    final buffer = StringBuffer()
      ..writeln('Hello $customerName,')
      ..writeln(
        'Please find attached invoice *$invoiceNumber* from *$businessName* for *$amount*.',
      );

    if (upiId != null && upiId.trim().isNotEmpty) {
      buffer.writeln('Pay via UPI: ${upiId.trim()}');
    }

    if (includeFreeFooter) {
      buffer.writeln('\nCreated with Invoice Generator');
    }

    return buffer.toString().trim();
  }
}
