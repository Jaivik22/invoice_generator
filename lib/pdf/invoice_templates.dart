import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/india/indian_number_format.dart';

// --------------------------------------------------
// DATA MODELS
// --------------------------------------------------
enum SignatoryAlignment { left, center, right }

class InvoiceItem {
  final String description;
  final double quantity;
  final double price;
  final double lineTotal;

  const InvoiceItem({
    required this.description,
    required this.quantity,
    required this.price,
    required this.lineTotal,
  });
}

class InvoiceData {
  // Business
  final String businessName;
  final String businessAddress;
  final String businessEmail;
  final String businessPhone;
  final String businessGstin;
  final Uint8List? logoBytes;
  final Uint8List? signatureBytes;
  final Uint8List? stampBytes;
  final bool showSignatory;
  final SignatoryAlignment signatoryAlignment;
  final String? upiUri;

  // Client
  final String clientName;
  final String clientCompany;
  final String clientAddress;
  final String clientEmail;
  final String clientGstin;

  // Meta
  final String invoiceNumber;
  final String issueDate;
  final String dueDate;
  final String currencySymbol;
  final double taxPercentage;
  final double discountPercentage;
  final bool isInterState;
  final bool isEstimate;

  // Items
  final List<InvoiceItem> items;

  // Summary
  final double grossSubtotal;
  final double discountAmount;
  final double subtotal;
  final double taxAmount;
  final double grandTotal;
  final String notes;

  const InvoiceData({
    required this.businessName,
    required this.businessAddress,
    required this.businessEmail,
    required this.businessPhone,
    this.businessGstin = '',
    this.logoBytes,
    this.signatureBytes,
    this.stampBytes,
    this.showSignatory = true,
    this.signatoryAlignment = SignatoryAlignment.right,
    required this.clientName,
    required this.clientCompany,
    required this.clientAddress,
    required this.clientEmail,
    this.clientGstin = '',
    required this.invoiceNumber,
    required this.issueDate,
    required this.dueDate,
    this.currencySymbol = '₹',
    required this.taxPercentage,
    this.discountPercentage = 0.0,
    this.isInterState = false,
    this.isEstimate = false,
    required this.items,
    double? grossSubtotal,
    this.discountAmount = 0.0,
    required this.subtotal,
    required this.taxAmount,
    required this.grandTotal,
    required this.notes,
    this.upiUri,
  }) : grossSubtotal = grossSubtotal ?? subtotal;
}

class PdfInvoiceFonts {
  final pw.Font regular;
  final pw.Font bold;

  const PdfInvoiceFonts({
    required this.regular,
    required this.bold,
  });

  pw.ThemeData get theme => pw.ThemeData.withFont(
        base: regular,
        bold: bold,
      );
}

// --------------------------------------------------
// SHARED HELPERS
// --------------------------------------------------
class InvoicePdf {
  static PdfColor hex(String value) {
    final color = value.replaceAll('#', '');
    return PdfColor(
      int.parse(color.substring(0, 2), radix: 16) / 255,
      int.parse(color.substring(2, 4), radix: 16) / 255,
      int.parse(color.substring(4, 6), radix: 16) / 255,
    );
  }

  static String money(InvoiceData d, double amount) {
    return '${d.currencySymbol}${amount.toStringAsFixed(2)}';
  }

  static pw.Widget text(
    String value, {
    double size = 9,
    PdfColor color = PdfColors.black,
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Text(
      value,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: size,
        color: color,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    );
  }

  static pw.Widget gap([double height = 8]) => pw.SizedBox(height: height);

  static pw.Widget line({
    PdfColor color = PdfColors.grey300,
    double thickness = 0.7,
  }) {
    return pw.Container(
      height: thickness,
      color: color,
    );
  }

  static pw.Widget logo(
    InvoiceData d, {
    double width = 65,
    double height = 55,
  }) {
    if (d.logoBytes == null || d.logoBytes!.isEmpty) {
      return pw.SizedBox.shrink();
    }
    return pw.Container(
      width: width,
      height: height,
      alignment: pw.Alignment.centerLeft,
      child: pw.Image(
        pw.MemoryImage(d.logoBytes!),
        fit: pw.BoxFit.contain,
      ),
    );
  }

  static pw.Widget businessInfo(
    InvoiceData d, {
    PdfColor color = PdfColors.grey700,
    double size = 8,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (d.businessAddress.isNotEmpty) ...[
          text(d.businessAddress, color: color, size: size),
          gap(3),
        ],
        if (d.businessEmail.isNotEmpty) ...[
          text(d.businessEmail, color: color, size: size),
          gap(3),
        ],
        if (d.businessPhone.isNotEmpty) ...[
          text(d.businessPhone, color: color, size: size),
          gap(3),
        ],
        if (d.businessGstin.isNotEmpty)
          text('GSTIN: ${d.businessGstin}', color: color, size: size, bold: true),
      ],
    );
  }

  static pw.Widget clientInfo(
    InvoiceData d, {
    PdfColor color = PdfColors.grey700,
    double size = 9,
  }) {
    final primaryName = d.clientCompany.isNotEmpty
        ? d.clientCompany
        : (d.clientName.isNotEmpty ? d.clientName : 'Client');
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        text(
          primaryName,
          size: size + 1,
          color: color,
          bold: true,
        ),
        if (d.clientName.isNotEmpty && d.clientCompany.isNotEmpty)
          text(d.clientName, color: color, size: size),
        if (d.clientAddress.isNotEmpty)
          text(d.clientAddress, color: color, size: size),
        if (d.clientEmail.isNotEmpty)
          text(d.clientEmail, color: color, size: size),
        if (d.clientGstin.isNotEmpty)
          text('GSTIN: ${d.clientGstin}', color: color, size: size, bold: true),
      ],
    );
  }

  static pw.Widget metaInfo(
    InvoiceData d, {
    PdfColor color = PdfColors.grey700,
    double size = 9,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        text('Invoice: ${d.invoiceNumber}', size: size, color: color, bold: true),
        gap(4),
        text('Issue Date: ${d.issueDate}', size: size, color: color),
        gap(4),
        text('Due Date: ${d.dueDate}', size: size, color: color),
      ],
    );
  }

  static pw.Widget sectionLabel(
    String value, {
    PdfColor color = PdfColors.grey700,
    double size = 8,
  }) {
    return text(
      value.toUpperCase(),
      size: size,
      color: color,
      bold: true,
    );
  }

  static pw.Widget itemTable(
    InvoiceData d, {
    required PdfColor headerColor,
    required PdfColor headerTextColor,
    required PdfColor borderColor,
    required PdfColor alternateColor,
    double fontSize = 8,
    bool showBorders = true,
    bool compact = false,
  }) {
    final border = showBorders
        ? pw.TableBorder.all(
            color: borderColor,
            width: 0.5,
          )
        : pw.TableBorder(
            horizontalInside: pw.BorderSide(
              color: borderColor,
              width: 0.5,
            ),
          );

    return pw.Table(
      border: border,
      columnWidths: {
        0: const pw.FlexColumnWidth(4),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(1.5),
        3: const pw.FlexColumnWidth(1.7),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: headerColor),
          children: [
            _cell('DESCRIPTION', headerTextColor, fontSize, true, compact),
            _cell('QTY', headerTextColor, fontSize, true, compact,
                align: pw.TextAlign.center),
            _cell('PRICE', headerTextColor, fontSize, true, compact,
                align: pw.TextAlign.right),
            _cell('TOTAL', headerTextColor, fontSize, true, compact,
                align: pw.TextAlign.right),
          ],
        ),
        ...List.generate(d.items.length, (index) {
          final item = d.items[index];
          return pw.TableRow(
            decoration: pw.BoxDecoration(
              color: index.isEven ? PdfColors.white : alternateColor,
            ),
            children: [
              _cell(
                item.description.isEmpty ? 'Item' : item.description,
                PdfColors.black,
                fontSize,
                false,
                compact,
              ),
              _cell(
                _qty(item.quantity),
                PdfColors.black,
                fontSize,
                false,
                compact,
                align: pw.TextAlign.center,
              ),
              _cell(
                money(d, item.price),
                PdfColors.black,
                fontSize,
                false,
                compact,
                align: pw.TextAlign.right,
              ),
              _cell(
                money(d, item.lineTotal),
                PdfColors.black,
                fontSize,
                false,
                compact,
                align: pw.TextAlign.right,
              ),
            ],
          );
        }),
      ],
    );
  }

  static String _qty(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  static pw.Widget _cell(
    String value,
    PdfColor color,
    double size,
    bool bold,
    bool compact, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        horizontal: 6,
        vertical: compact ? 5 : 9,
      ),
      child: text(
        value,
        size: size,
        color: color,
        bold: bold,
        align: align,
      ),
    );
  }

  static pw.Widget summary(
    InvoiceData d, {
    required PdfColor labelColor,
    required PdfColor totalColor,
    required PdfColor borderColor,
    double fontSize = 9,
    bool showGstSplit = false,
    bool compact = false,
  }) {
    final halfTax = d.taxAmount / 2;
    final vertical = compact ? 4.0 : 7.0;

    pw.Widget row(
      String label,
      double amount, {
      bool bold = false,
      PdfColor? color,
      bool isNegative = false,
    }) {
      final formatted =
          isNegative ? '-${money(d, amount)}' : money(d, amount);
      return pw.Padding(
        padding: pw.EdgeInsets.symmetric(vertical: vertical),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            text(label, size: fontSize, color: color ?? labelColor, bold: bold),
            text(formatted, size: fontSize, color: color ?? labelColor, bold: bold),
          ],
        ),
      );
    }

    return pw.Column(
      children: [
        row('Subtotal', d.grossSubtotal),
        if (d.discountPercentage > 0)
          row(
            'Discount (${d.discountPercentage.toStringAsFixed(1)}%)',
            d.discountAmount,
            isNegative: true,
          ),
        if (showGstSplit) ...[
          if (d.isInterState)
            row('IGST (${d.taxPercentage.toStringAsFixed(2)}%)', d.taxAmount)
          else ...[
            row('CGST (${(d.taxPercentage / 2).toStringAsFixed(2)}%)', halfTax),
            row('SGST (${(d.taxPercentage / 2).toStringAsFixed(2)}%)', halfTax),
          ],
        ] else
          row('Tax (${d.taxPercentage.toStringAsFixed(2)}%)', d.taxAmount),
        pw.Container(
          margin: const pw.EdgeInsets.symmetric(vertical: 3),
          child: line(color: borderColor),
        ),
        row(
          'GRAND TOTAL',
          d.grandTotal,
          bold: true,
          color: totalColor,
        ),
      ],
    );
  }

  static pw.Widget signatory(
    InvoiceData d, {
    required PdfColor color,
    required PdfColor borderColor,
    PdfColor? subColor,
    bool showEvenIfEmpty = true,
  }) {
    if (!d.showSignatory) {
      return pw.SizedBox();
    }
    final hasSig = d.signatureBytes != null && d.signatureBytes!.isNotEmpty;
    final hasStamp = d.stampBytes != null && d.stampBytes!.isNotEmpty;
    if (!showEvenIfEmpty && !hasSig && !hasStamp) {
      return pw.SizedBox();
    }

    final align = switch (d.signatoryAlignment) {
      SignatoryAlignment.left => pw.Alignment.centerLeft,
      SignatoryAlignment.center => pw.Alignment.center,
      SignatoryAlignment.right => pw.Alignment.centerRight,
    };

    final bizName = d.businessName.isEmpty ? 'Business' : d.businessName;
    return pw.Align(
      alignment: align,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (hasSig || hasStamp)
            pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (hasStamp)
                  pw.Image(
                    pw.MemoryImage(d.stampBytes!),
                    width: 44,
                    height: 44,
                    fit: pw.BoxFit.contain,
                  ),
                if (hasStamp && hasSig) pw.SizedBox(width: 8),
                if (hasSig)
                  pw.Image(
                    pw.MemoryImage(d.signatureBytes!),
                    width: 105,
                    height: 38,
                    fit: pw.BoxFit.contain,
                  ),
              ],
            )
          else
            pw.SizedBox(height: 30),
          pw.SizedBox(height: 4),
          pw.Container(
            width: 175,
            padding: const pw.EdgeInsets.only(top: 5),
            decoration: pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: borderColor)),
            ),
            child: pw.Column(
              children: [
                text(
                  'Authorized Signatory',
                  size: 9,
                  bold: true,
                  color: color,
                  align: pw.TextAlign.center,
                ),
                if (subColor != null) ...[
                  gap(3),
                  text(
                    bizName,
                    size: 8,
                    color: subColor,
                    align: pw.TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget notes(
    InvoiceData d, {
    PdfColor color = PdfColors.grey700,
  }) {
    final hasNotes = d.notes.trim().isNotEmpty;
    final hasQr = d.upiUri != null && d.upiUri!.trim().isNotEmpty;
    if (!hasNotes && !hasQr) {
      return pw.SizedBox();
    }
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (hasNotes)
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                sectionLabel('Notes', color: color),
                gap(5),
                text(d.notes, color: color, size: 8),
              ],
            ),
          ),
        if (hasQr) ...[
          if (hasNotes) pw.SizedBox(width: 12),
          pw.Column(
            children: [
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: d.upiUri!,
                width: 54,
                height: 54,
              ),
              gap(3),
              text('Scan to Pay (UPI)', size: 7, color: color, bold: true),
            ],
          ),
        ],
      ],
    );
  }

  static pw.Widget footer({
    String message = 'Thank you for your business.',
    PdfColor color = PdfColors.grey600,
  }) {
    return pw.Column(
      children: [
        line(color: PdfColors.grey300),
        gap(6),
        text(message, size: 8, color: color, align: pw.TextAlign.center),
      ],
    );
  }

  static pw.Widget pageFooter(
    pw.Context context, {
    PdfColor color = PdfColors.grey600,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        text('Invoice Document', size: 7, color: color),
        text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          size: 7,
          color: color,
        ),
      ],
    );
  }
}

// --------------------------------------------------
// 5 TEMPLATES (MultiPage-safe, no pw.Spacer)
// --------------------------------------------------
class InvoiceTemplates {
  static pw.MultiPage classicGst(
    InvoiceData d, {
    PdfInvoiceFonts? fonts,
  }) {
    final navy = InvoicePdf.hex('#17365D');
    final grey = InvoicePdf.hex('#64748B');
    final border = InvoicePdf.hex('#CBD5E1');
    final bizName = d.businessName.isEmpty ? 'Your Business' : d.businessName;

    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      theme: fonts?.theme,
      footer: (context) => InvoicePdf.pageFooter(context, color: grey),
      build: (context) => [
        pw.Center(
          child: InvoicePdf.text(
            d.isEstimate ? 'ESTIMATE / QUOTATION' : 'TAX INVOICE',
            size: 19,
            bold: true,
            color: navy,
          ),
        ),
        InvoicePdf.gap(15),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: border),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              InvoicePdf.logo(d),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.text(bizName, size: 15, bold: true, color: navy),
                    InvoicePdf.gap(6),
                    InvoicePdf.businessInfo(d),
                  ],
                ),
              ),
              InvoicePdf.metaInfo(d, color: navy),
            ],
          ),
        ),
        InvoicePdf.gap(12),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: border),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.sectionLabel('Bill To', color: navy),
                    InvoicePdf.gap(7),
                    InvoicePdf.clientInfo(d),
                  ],
                ),
              ),
              pw.Container(width: 1, height: 75, color: border),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.sectionLabel('Invoice Details', color: navy),
                    InvoicePdf.gap(7),
                    InvoicePdf.text('Invoice No: ${d.invoiceNumber}', size: 9),
                    InvoicePdf.text('Date: ${d.issueDate}', size: 9),
                    InvoicePdf.text('Due: ${d.dueDate}', size: 9),
                    InvoicePdf.text(
                      'GST: ${d.taxPercentage.toStringAsFixed(2)}%',
                      size: 9,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        InvoicePdf.gap(16),
        InvoicePdf.sectionLabel('Particulars', color: navy),
        InvoicePdf.gap(7),
        InvoicePdf.itemTable(
          d,
          headerColor: navy,
          headerTextColor: PdfColors.white,
          borderColor: border,
          alternateColor: PdfColors.grey100,
          fontSize: 8,
        ),
        InvoicePdf.gap(12),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 230,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: border),
            ),
            child: InvoicePdf.summary(
              d,
              labelColor: grey,
              totalColor: navy,
              borderColor: border,
              showGstSplit: true,
            ),
          ),
        ),
        InvoicePdf.gap(12),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            border: pw.Border.all(color: border),
          ),
          child: InvoicePdf.text(
            'Amount in Words: ${IndianNumberFormat.paiseToEnglishWords((d.grandTotal * 100).round())}',
            size: 8.5,
            color: navy,
            bold: true,
          ),
        ),
        InvoicePdf.gap(14),
        InvoicePdf.notes(d),
        InvoicePdf.gap(18),
        InvoicePdf.signatory(
          d,
          color: navy,
          borderColor: border,
          subColor: grey,
        ),
        InvoicePdf.gap(20),
        InvoicePdf.footer(color: grey),
      ],
    );
  }

  static pw.MultiPage modernMinimal(
    InvoiceData d, {
    PdfInvoiceFonts? fonts,
  }) {
    final green = InvoicePdf.hex('#16A085');
    final grey = InvoicePdf.hex('#64748B');
    final light = InvoicePdf.hex('#F0FDF9');
    final bizName = d.businessName.isEmpty ? 'Your Business' : d.businessName;

    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      theme: fonts?.theme,
      footer: (context) => InvoicePdf.pageFooter(context, color: grey),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            color: green,
            borderRadius: pw.BorderRadius.circular(12),
          ),
          child: pw.Row(
            children: [
              InvoicePdf.logo(d, width: 60),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.text(
                      bizName,
                      size: 17,
                      color: PdfColors.white,
                      bold: true,
                    ),
                    InvoicePdf.gap(5),
                    InvoicePdf.businessInfo(
                      d,
                      color: PdfColors.white,
                      size: 8,
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  InvoicePdf.text(
                    d.isEstimate ? 'ESTIMATE' : 'INVOICE',
                    size: 20,
                    color: PdfColors.white,
                    bold: true,
                  ),
                  InvoicePdf.gap(6),
                  InvoicePdf.text(
                    '#${d.invoiceNumber}',
                    size: 10,
                    color: PdfColors.white,
                  ),
                ],
              ),
            ],
          ),
        ),
        InvoicePdf.gap(30),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  InvoicePdf.sectionLabel('Billed To', color: green),
                  InvoicePdf.gap(10),
                  InvoicePdf.clientInfo(d),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                InvoicePdf.sectionLabel('Invoice Date', color: grey),
                InvoicePdf.gap(5),
                InvoicePdf.text(d.issueDate, size: 10, bold: true),
                InvoicePdf.gap(12),
                InvoicePdf.sectionLabel('Due Date', color: grey),
                InvoicePdf.gap(5),
                InvoicePdf.text(d.dueDate, size: 10, bold: true),
              ],
            ),
          ],
        ),
        InvoicePdf.gap(30),
        InvoicePdf.itemTable(
          d,
          headerColor: light,
          headerTextColor: green,
          borderColor: PdfColors.grey300,
          alternateColor: PdfColors.white,
          fontSize: 9,
          showBorders: false,
        ),
        InvoicePdf.gap(22),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: InvoicePdf.notes(d, color: grey)),
            pw.SizedBox(width: 15),
            pw.Container(
              width: 220,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: light,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: InvoicePdf.summary(
                d,
                labelColor: grey,
                totalColor: green,
                borderColor: PdfColors.grey300,
              ),
            ),
          ],
        ),
        InvoicePdf.gap(20),
        InvoicePdf.signatory(
          d,
          color: green,
          borderColor: PdfColors.grey300,
          showEvenIfEmpty: false,
        ),
        InvoicePdf.gap(20),
        InvoicePdf.footer(
          message: 'Thank you for choosing $bizName.',
          color: grey,
        ),
      ],
    );
  }

  static pw.MultiPage corporatePro(
    InvoiceData d, {
    PdfInvoiceFonts? fonts,
  }) {
    final navy = InvoicePdf.hex('#142D4E');
    final grey = InvoicePdf.hex('#64748B');
    final light = InvoicePdf.hex('#F1F5F9');
    final border = InvoicePdf.hex('#CBD5E1');
    final bizName = d.businessName.isEmpty ? 'Your Business' : d.businessName;

    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      theme: fonts?.theme,
      footer: (context) => InvoicePdf.pageFooter(context, color: grey),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            color: navy,
            borderRadius: pw.BorderRadius.circular(5),
          ),
          child: pw.Row(
            children: [
              InvoicePdf.logo(d),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.text(
                      bizName,
                      size: 16,
                      bold: true,
                      color: PdfColors.white,
                    ),
                    InvoicePdf.gap(6),
                    InvoicePdf.businessInfo(d, color: PdfColors.grey300),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  InvoicePdf.text(
                    d.isEstimate ? 'ESTIMATE' : 'INVOICE',
                    size: 23,
                    bold: true,
                    color: PdfColors.white,
                  ),
                  InvoicePdf.gap(6),
                  InvoicePdf.text(
                    d.invoiceNumber,
                    size: 11,
                    color: PdfColors.white,
                  ),
                ],
              ),
            ],
          ),
        ),
        InvoicePdf.gap(25),
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: light,
            borderRadius: pw.BorderRadius.circular(5),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.sectionLabel(
                      'Customer Information',
                      color: navy,
                    ),
                    InvoicePdf.gap(10),
                    InvoicePdf.clientInfo(d),
                  ],
                ),
              ),
              pw.Container(width: 1, height: 85, color: border),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.sectionLabel(
                      'Invoice Information',
                      color: navy,
                    ),
                    InvoicePdf.gap(10),
                    InvoicePdf.text('Invoice No: ${d.invoiceNumber}', size: 9),
                    InvoicePdf.gap(5),
                    InvoicePdf.text('Issue Date: ${d.issueDate}', size: 9),
                    InvoicePdf.gap(5),
                    InvoicePdf.text('Due Date: ${d.dueDate}', size: 9),
                  ],
                ),
              ),
            ],
          ),
        ),
        InvoicePdf.gap(25),
        InvoicePdf.sectionLabel('Services / Products', color: navy),
        InvoicePdf.gap(10),
        InvoicePdf.itemTable(
          d,
          headerColor: navy,
          headerTextColor: PdfColors.white,
          borderColor: border,
          alternateColor: light,
          fontSize: 8,
        ),
        InvoicePdf.gap(15),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 235,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: border),
            ),
            child: InvoicePdf.summary(
              d,
              labelColor: grey,
              totalColor: navy,
              borderColor: border,
            ),
          ),
        ),
        InvoicePdf.gap(22),
        if (d.notes.trim().isNotEmpty) ...[
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: light,
              border: pw.Border(
                left: pw.BorderSide(color: navy, width: 4),
              ),
            ),
            child: InvoicePdf.notes(d),
          ),
          InvoicePdf.gap(25),
        ],
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            InvoicePdf.text(
              'Payment is due by ${d.dueDate}.',
              size: 9,
              color: grey,
            ),
            InvoicePdf.gap(5),
            InvoicePdf.text(
              'We appreciate your continued partnership.',
              size: 9,
              color: grey,
            ),
            InvoicePdf.gap(14),
            InvoicePdf.signatory(
              d,
              color: navy,
              borderColor: border,
            ),
          ],
        ),
        InvoicePdf.gap(20),
        InvoicePdf.footer(
          message: '$bizName | Official Invoice',
          color: grey,
        ),
      ],
    );
  }

  static pw.MultiPage compactRetail(
    InvoiceData d, {
    PdfInvoiceFonts? fonts,
  }) {
    final slate = InvoicePdf.hex('#334155');
    final grey = InvoicePdf.hex('#64748B');
    final border = InvoicePdf.hex('#CBD5E1');
    final bizName = d.businessName.isEmpty ? 'Your Store' : d.businessName;

    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(25),
      theme: fonts?.theme,
      footer: (context) => InvoicePdf.pageFooter(context, color: grey),
      build: (context) => [
        pw.Center(
          child: pw.Column(
            children: [
              InvoicePdf.logo(d, width: 55, height: 42),
              InvoicePdf.text(
                bizName,
                size: 17,
                bold: true,
                color: slate,
                align: pw.TextAlign.center,
              ),
              InvoicePdf.gap(4),
              if (d.businessAddress.isNotEmpty)
                InvoicePdf.text(
                  d.businessAddress,
                  size: 8,
                  color: grey,
                  align: pw.TextAlign.center,
                ),
              if (d.businessPhone.isNotEmpty || d.businessEmail.isNotEmpty)
                InvoicePdf.text(
                  [
                    if (d.businessPhone.isNotEmpty) d.businessPhone,
                    if (d.businessEmail.isNotEmpty) d.businessEmail,
                  ].join(' | '),
                  size: 8,
                  color: grey,
                  align: pw.TextAlign.center,
                ),
            ],
          ),
        ),
        InvoicePdf.gap(12),
        InvoicePdf.line(color: slate, thickness: 1.5),
        InvoicePdf.gap(8),
        pw.Center(
          child: InvoicePdf.text(
            d.isEstimate ? 'ESTIMATE / QUOTE' : 'INVOICE / BILL',
            size: 14,
            bold: true,
            color: slate,
          ),
        ),
        InvoicePdf.gap(10),
        pw.Container(
          padding: const pw.EdgeInsets.all(9),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            border: pw.Border.all(color: border),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    InvoicePdf.text('CUSTOMER', size: 7, color: grey, bold: true),
                    InvoicePdf.gap(4),
                    InvoicePdf.clientInfo(d, size: 8),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  InvoicePdf.text(
                    'Bill No: ${d.invoiceNumber}',
                    size: 8,
                    bold: true,
                    color: slate,
                  ),
                  InvoicePdf.text('Date: ${d.issueDate}', size: 8, color: grey),
                  InvoicePdf.text('Due: ${d.dueDate}', size: 8, color: grey),
                ],
              ),
            ],
          ),
        ),
        InvoicePdf.gap(12),
        InvoicePdf.itemTable(
          d,
          headerColor: slate,
          headerTextColor: PdfColors.white,
          borderColor: border,
          alternateColor: PdfColors.grey100,
          fontSize: 7,
          compact: true,
        ),
        InvoicePdf.gap(10),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 205,
            padding: const pw.EdgeInsets.all(9),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: border),
            ),
            child: InvoicePdf.summary(
              d,
              labelColor: grey,
              totalColor: slate,
              borderColor: border,
              fontSize: 8,
              compact: true,
            ),
          ),
        ),
        InvoicePdf.gap(12),
        InvoicePdf.notes(d, color: grey),
        InvoicePdf.gap(10),
        InvoicePdf.signatory(
          d,
          color: slate,
          borderColor: border,
          showEvenIfEmpty: false,
        ),
        InvoicePdf.gap(12),
        InvoicePdf.line(color: border),
        InvoicePdf.gap(8),
        InvoicePdf.text(
          'Goods once sold are subject to the applicable store policy.',
          size: 7,
          color: grey,
          align: pw.TextAlign.center,
        ),
        InvoicePdf.gap(5),
        InvoicePdf.text(
          'Thank you for shopping with us!',
          size: 9,
          bold: true,
          color: slate,
          align: pw.TextAlign.center,
        ),
      ],
    );
  }

  static pw.MultiPage creativeBranded(
    InvoiceData d, {
    PdfInvoiceFonts? fonts,
  }) {
    final purple = InvoicePdf.hex('#18181B'); // Deep Charcoal Ink
    final orange = InvoicePdf.hex('#B45309'); // Warm Editorial Bronze
    final light = InvoicePdf.hex('#F4F4F5'); // Clean Alabaster Tint
    final grey = InvoicePdf.hex('#52525B');
    final bizName = d.businessName.isEmpty ? 'Your Studio' : d.businessName;

    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      theme: fonts?.theme,
      footer: (context) => InvoicePdf.pageFooter(context, color: grey),
      build: (context) => [
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: purple, width: 7),
            ),
          ),
          padding: const pw.EdgeInsets.only(left: 16),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  InvoicePdf.logo(d),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        InvoicePdf.text(
                          bizName.toUpperCase(),
                          size: 17,
                          bold: true,
                          color: purple,
                        ),
                        InvoicePdf.gap(6),
                        InvoicePdf.businessInfo(d, color: grey),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      InvoicePdf.text(
                        d.isEstimate ? 'ESTIMATE' : 'INVOICE',
                        size: 25,
                        bold: true,
                        color: purple,
                      ),
                      InvoicePdf.gap(5),
                      InvoicePdf.text(
                        '#${d.invoiceNumber}',
                        size: 10,
                        color: orange,
                        bold: true,
                      ),
                    ],
                  ),
                ],
              ),
              InvoicePdf.gap(25),
              pw.Container(height: 4, width: 75, color: orange),
              InvoicePdf.gap(20),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        InvoicePdf.text(
                          'PREPARED FOR',
                          size: 8,
                          color: orange,
                          bold: true,
                        ),
                        InvoicePdf.gap(8),
                        InvoicePdf.clientInfo(d),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      InvoicePdf.text(
                        'ISSUED',
                        size: 8,
                        color: grey,
                        bold: true,
                      ),
                      InvoicePdf.gap(5),
                      InvoicePdf.text(d.issueDate, size: 10, bold: true),
                      InvoicePdf.gap(12),
                      InvoicePdf.text(
                        'DUE DATE',
                        size: 8,
                        color: grey,
                        bold: true,
                      ),
                      InvoicePdf.gap(5),
                      InvoicePdf.text(d.dueDate, size: 10, bold: true),
                    ],
                  ),
                ],
              ),
              InvoicePdf.gap(30),
              InvoicePdf.text(
                'PROJECT BREAKDOWN',
                size: 11,
                bold: true,
                color: purple,
              ),
              InvoicePdf.gap(12),
              InvoicePdf.itemTable(
                d,
                headerColor: purple,
                headerTextColor: PdfColors.white,
                borderColor: light,
                alternateColor: light,
                fontSize: 8,
                showBorders: false,
              ),
              InvoicePdf.gap(22),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(child: InvoicePdf.notes(d, color: grey)),
                  pw.SizedBox(width: 15),
                  pw.Container(
                    width: 215,
                    padding: const pw.EdgeInsets.all(14),
                    decoration: pw.BoxDecoration(
                      color: light,
                      border: pw.Border(
                        top: pw.BorderSide(color: orange, width: 3),
                      ),
                    ),
                    child: InvoicePdf.summary(
                      d,
                      labelColor: grey,
                      totalColor: purple,
                      borderColor: PdfColors.grey300,
                    ),
                  ),
                ],
              ),
              InvoicePdf.gap(20),
              InvoicePdf.signatory(
                d,
                color: purple,
                borderColor: PdfColors.grey300,
                showEvenIfEmpty: false,
              ),
              InvoicePdf.gap(22),
              pw.Container(
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  color: purple,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: InvoicePdf.text(
                        'THANK YOU FOR CREATING WITH US.',
                        size: 10,
                        color: PdfColors.white,
                        bold: true,
                      ),
                    ),
                    pw.Container(width: 35, height: 4, color: orange),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
