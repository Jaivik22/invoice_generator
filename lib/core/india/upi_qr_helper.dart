/// Generates NPCI-compliant UPI payment URIs for embedding as QR codes on PDFs.
class UpiQrHelper {
  UpiQrHelper._();

  /// Returns a `upi://pay?...` URI string, or null if [upiId] is empty.
  static String? buildPaymentUri({
    required String upiId,
    required String payeeName,
    int? amountPaise,
    String? invoiceNumber,
  }) {
    final pa = upiId.trim();
    if (pa.isEmpty) return null;

    final params = <String, String>{
      'pa': pa,
      'pn': payeeName.trim().isEmpty ? 'Merchant' : payeeName.trim(),
      'cu': 'INR',
    };

    if (amountPaise != null && amountPaise > 0) {
      final rupees = amountPaise ~/ 100;
      final remPaise = amountPaise % 100;
      params['am'] = '$rupees.${remPaise.toString().padLeft(2, '0')}';
    }

    if (invoiceNumber != null && invoiceNumber.trim().isNotEmpty) {
      params['tn'] = 'Invoice ${invoiceNumber.trim()}';
    }

    return Uri(scheme: 'upi', host: 'pay', queryParameters: params).toString();
  }
}
