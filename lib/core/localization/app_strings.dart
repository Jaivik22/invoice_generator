/// Minimal English & Hindi UI strings for the India-first v1.0 scope.
enum AppLanguage { en, hi }

class AppStrings {
  final AppLanguage language;

  const AppStrings(this.language);

  bool get isHindi => language == AppLanguage.hi;

  String get newInvoice => isHindi ? 'नया बिल बनाएं' : 'New Invoice';
  String get taxInvoice => isHindi ? 'टैक्स इनवॉइस' : 'Tax Invoice';
  String get billOfSupply => isHindi ? 'बिल ऑफ सप्लाई' : 'Bill of Supply';
  String get quotation => isHindi ? 'कोटेशन' : 'Quotation';
  String get customer => isHindi ? 'ग्राहक' : 'Customer';
  String get items => isHindi ? 'सामान / सेवाएं' : 'Items';
  String get details => isHindi ? 'विवरण' : 'Details';
  String get grandTotal => isHindi ? 'कुल राशि' : 'Grand Total';
  String get previewAndShare => isHindi ? 'प्रीव्यू और शेयर' : 'Preview & Share';
  String get shareOnWhatsApp => isHindi ? 'WhatsApp पर भेजें' : 'Share on WhatsApp';
  String get amountInWords => isHindi ? 'शब्दों में राशि' : 'Amount in Words';
  String get backupRestore => isHindi ? 'बैकअप और रिस्टोर' : 'Backup & Restore';
}
