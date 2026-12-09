import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;
import '../../../pdf/invoice_templates.dart';
import '../../../core/calculation/invoice_calculator.dart';
import '../domain/invoice_template.dart';

class InvoicePdfLineItem {
  const InvoicePdfLineItem({
    required this.description,
    required this.quantity,
    required this.price,
  });

  final String description;
  final double quantity;
  final double price;

  double get lineTotal => quantity * price;
}

class InvoicePdfPayload {
  const InvoicePdfPayload({
    required this.businessName,
    required this.businessAddress,
    required this.businessEmail,
    required this.businessPhone,
    this.businessGstin = '',
    required this.clientName,
    required this.clientCompany,
    required this.clientAddress,
    required this.clientEmail,
    this.clientGstin = '',
    required this.invoiceNumber,
    required this.issueDate,
    required this.dueDate,
    required this.currencySymbol,
    required this.taxPercentage,
    this.discountPercentage = 0.0,
    this.isInterState = false,
    this.isEstimate = false,
    required this.items,
    required this.notes,
    this.logoBytes,
    this.signatureBytes,
    this.stampBytes,
    this.showSignatory = true,
    this.signatoryAlignment = SignatoryAlignment.right,
    this.upiUri,
  });

  InvoicePdfPayload copyWith({
    bool? showSignatory,
    SignatoryAlignment? signatoryAlignment,
  }) {
    return InvoicePdfPayload(
      businessName: businessName,
      businessAddress: businessAddress,
      businessEmail: businessEmail,
      businessPhone: businessPhone,
      businessGstin: businessGstin,
      clientName: clientName,
      clientCompany: clientCompany,
      clientAddress: clientAddress,
      clientEmail: clientEmail,
      clientGstin: clientGstin,
      invoiceNumber: invoiceNumber,
      issueDate: issueDate,
      dueDate: dueDate,
      currencySymbol: currencySymbol,
      taxPercentage: taxPercentage,
      discountPercentage: discountPercentage,
      isInterState: isInterState,
      isEstimate: isEstimate,
      items: items,
      notes: notes,
      logoBytes: logoBytes,
      signatureBytes: signatureBytes,
      stampBytes: stampBytes,
      showSignatory: showSignatory ?? this.showSignatory,
      signatoryAlignment: signatoryAlignment ?? this.signatoryAlignment,
      upiUri: upiUri,
    );
  }

  final String businessName;
  final String businessAddress;
  final String businessEmail;
  final String businessPhone;
  final String businessGstin;
  final String clientName;
  final String clientCompany;
  final String clientAddress;
  final String clientEmail;
  final String clientGstin;
  final String invoiceNumber;
  final String issueDate;
  final String dueDate;
  final String currencySymbol;
  final double taxPercentage;
  final double discountPercentage;
  final bool isInterState;
  final bool isEstimate;
  final List<InvoicePdfLineItem> items;
  final String notes;
  final Uint8List? logoBytes;
  final Uint8List? signatureBytes;
  final Uint8List? stampBytes;
  final bool showSignatory;
  final SignatoryAlignment signatoryAlignment;
  final String? upiUri;

  double get grossSubtotal =>
      items.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get discountAmount =>
      grossSubtotal * (discountPercentage / 100.0);

  double get subtotal =>
      (grossSubtotal - discountAmount).clamp(0.0, double.infinity);

  double get taxAmount => subtotal * (taxPercentage / 100.0);

  double get grandTotal => subtotal + taxAmount;

  /// Uses the same integer-paise rounding rules as invoice calculations.
  int get grandTotalPaise {
    final result = InvoiceCalculator.calculate(
      items: items.map((item) => InvoiceLineInput(
        name: item.description,
        quantityMillis: (item.quantity * 1000).round(),
        ratePaise: (item.price * 100).round(),
        gstRateBps: (taxPercentage * 100).round(),
      )).toList(),
      documentType: isEstimate ? DocumentType.quotation : DocumentType.taxInvoice,
      businessStateCode: '27',
      placeOfSupplyStateCode: isInterState ? '29' : '27',
      enableRoundOff: false,
    );
    return result.grandTotalPaise;
  }
}

/// Builds a styled A4 PDF document using the 5 [InvoiceTemplates].
class InvoicePdfBuilder {
  InvoicePdfBuilder._();

  static Future<Uint8List> build(
    InvoicePdfPayload data,
    InvoiceTemplateType template,
  ) async {
    PdfInvoiceFonts? fonts;
    try {
      final fontData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      final ttf = pw.Font.ttf(fontData);
      fonts = PdfInvoiceFonts(regular: ttf, bold: ttf);
    } catch (_) {
      // Fallback to default PDF font if asset isn't available in tests.
    }

    final invoiceData = InvoiceData(
      businessName: data.businessName,
      businessAddress: data.businessAddress,
      businessEmail: data.businessEmail,
      businessPhone: data.businessPhone,
      businessGstin: data.businessGstin,
      logoBytes: data.logoBytes,
      signatureBytes: data.signatureBytes,
      stampBytes: data.stampBytes,
      showSignatory: data.showSignatory,
      signatoryAlignment: data.signatoryAlignment,
      upiUri: data.upiUri,
      clientName: data.clientName,
      clientCompany: data.clientCompany,
      clientAddress: data.clientAddress,
      clientEmail: data.clientEmail,
      clientGstin: data.clientGstin,
      invoiceNumber: data.invoiceNumber,
      issueDate: data.issueDate,
      dueDate: data.dueDate,
      currencySymbol: data.currencySymbol,
      taxPercentage: data.taxPercentage,
      discountPercentage: data.discountPercentage,
      isInterState: data.isInterState,
      isEstimate: data.isEstimate,
      items: data.items
          .map(
            (e) => InvoiceItem(
              description: e.description,
              quantity: e.quantity,
              price: e.price,
              lineTotal: e.lineTotal,
            ),
          )
          .toList(),
      grossSubtotal: data.grossSubtotal,
      discountAmount: data.discountAmount,
      subtotal: data.subtotal,
      taxAmount: data.taxAmount,
      grandTotal: data.grandTotal,
      notes: data.notes,
    );

    final pdf = pw.Document();
    final page = switch (template) {
      InvoiceTemplateType.classicGst =>
        InvoiceTemplates.classicGst(invoiceData, fonts: fonts),
      InvoiceTemplateType.modernMinimal =>
        InvoiceTemplates.modernMinimal(invoiceData, fonts: fonts),
      InvoiceTemplateType.corporatePro =>
        InvoiceTemplates.corporatePro(invoiceData, fonts: fonts),
      InvoiceTemplateType.compactRetail =>
        InvoiceTemplates.compactRetail(invoiceData, fonts: fonts),
      InvoiceTemplateType.creativeBranded =>
        InvoiceTemplates.creativeBranded(invoiceData, fonts: fonts),
    };

    pdf.addPage(page);
    return pdf.save();
  }
}
