/// Document types supported by the India-first invoice generator.
enum DocumentType {
  taxInvoice,
  billOfSupply, // Composition scheme: no tax lines
  quotation,
}

/// Discount type applied to a line item.
enum DiscountType {
  percent,
  flatPaise,
}

/// Input model for a single invoice line item.
///
/// [quantityMillis] is quantity * 1000 (e.g., 1.5 qty = 1500) to avoid floating-point drift.
/// [ratePaise] is unit price in integer paise (e.g., ₹100.00 = 10000).
/// [discountValue] is either basis points (percent * 100, e.g., 10% = 1000) or flat paise.
/// [gstRateBps] is GST rate in basis points (e.g., 18% = 1800, 5% = 500).
class InvoiceLineInput {
  final String name;
  final String? hsnSac;
  final int quantityMillis;
  final int ratePaise;
  final DiscountType discountType;
  final int discountValue;
  final int gstRateBps;

  const InvoiceLineInput({
    required this.name,
    this.hsnSac,
    required this.quantityMillis,
    required this.ratePaise,
    this.discountType = DiscountType.percent,
    this.discountValue = 0,
    this.gstRateBps = 0,
  });
}

/// Calculated breakdown for a single line item (all money in integer paise).
class CalculatedLine {
  final String name;
  final String? hsnSac;
  final int grossPaise;
  final int discountPaise;
  final int taxablePaise;
  final int gstRateBps;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final int totalTaxPaise;
  final int lineTotalPaise;

  const CalculatedLine({
    required this.name,
    this.hsnSac,
    required this.grossPaise,
    required this.discountPaise,
    required this.taxablePaise,
    required this.gstRateBps,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    required this.totalTaxPaise,
    required this.lineTotalPaise,
  });
}

/// Tax summary grouped by GST rate (in basis points).
class TaxRateSummary {
  final int gstRateBps;
  final int taxablePaise;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final int totalTaxPaise;

  const TaxRateSummary({
    required this.gstRateBps,
    required this.taxablePaise,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    required this.totalTaxPaise,
  });
}

/// Full calculated invoice result (all money in integer paise).
class CalculatedInvoice {
  final DocumentType documentType;
  final bool isInterState;
  final List<CalculatedLine> lines;
  final List<TaxRateSummary> taxSummary;
  final int subtotalGrossPaise;
  final int totalDiscountPaise;
  final int totalTaxablePaise;
  final int totalCgstPaise;
  final int totalSgstPaise;
  final int totalIgstPaise;
  final int totalTaxPaise;
  final int rawTotalPaise;
  final int roundOffPaise;
  final int grandTotalPaise;

  const CalculatedInvoice({
    required this.documentType,
    required this.isInterState,
    required this.lines,
    required this.taxSummary,
    required this.subtotalGrossPaise,
    required this.totalDiscountPaise,
    required this.totalTaxablePaise,
    required this.totalCgstPaise,
    required this.totalSgstPaise,
    required this.totalIgstPaise,
    required this.totalTaxPaise,
    required this.rawTotalPaise,
    required this.roundOffPaise,
    required this.grandTotalPaise,
  });
}

/// Pure, isolated calculation module with integer-only paise arithmetic.
///
/// Documented rounding rule:
/// - Line gross, discount, and tax are rounded half-up to the nearest paise.
/// - For intra-state CGST+SGST, if total tax is odd paise, CGST gets `totalTax ~/ 2`
///   and SGST gets `totalTax - cgst` so `cgst + sgst == totalTax` always holds.
/// - Invoice grand total is rounded half-up to the nearest rupee (100 paise) when
///   [enableRoundOff] is true, with an explicit [roundOffPaise] line.
class InvoiceCalculator {
  InvoiceCalculator._();

  static CalculatedInvoice calculate({
    required List<InvoiceLineInput> items,
    required DocumentType documentType,
    required String businessStateCode,
    required String placeOfSupplyStateCode,
    bool enableRoundOff = true,
  }) {
    final isInterState =
        businessStateCode.trim() != placeOfSupplyStateCode.trim();
    final isTaxExemptDoc = documentType == DocumentType.billOfSupply;

    final calculatedLines = <CalculatedLine>[];
    final summaryByRate = <int, _MutableTaxSummary>{};

    int subtotalGross = 0;
    int totalDiscount = 0;
    int totalTaxable = 0;
    int totalCgst = 0;
    int totalSgst = 0;
    int totalIgst = 0;

    for (final item in items) {
      // gross = (quantityMillis * ratePaise) / 1000, rounded half-up
      final gross = _divRoundHalfUp(item.quantityMillis * item.ratePaise, 1000);

      int discount;
      if (item.discountType == DiscountType.percent) {
        // discountValue is basis points (10% = 1000)
        discount = _divRoundHalfUp(gross * item.discountValue, 10000);
      } else {
        discount = item.discountValue;
      }

      // Clamp discount so it never goes negative or exceeds gross
      if (discount < 0) discount = 0;
      if (discount > gross) discount = gross;

      final taxable = gross - discount;
      final effectiveRateBps = isTaxExemptDoc ? 0 : item.gstRateBps;

      final totalLineTax = effectiveRateBps == 0
          ? 0
          : _divRoundHalfUp(taxable * effectiveRateBps, 10000);

      int cgst = 0;
      int sgst = 0;
      int igst = 0;

      if (totalLineTax > 0) {
        if (isInterState) {
          igst = totalLineTax;
        } else {
          cgst = totalLineTax ~/ 2;
          sgst = totalLineTax - cgst;
        }
      }

      final lineTotal = taxable + totalLineTax;

      calculatedLines.add(
        CalculatedLine(
          name: item.name,
          hsnSac: item.hsnSac,
          grossPaise: gross,
          discountPaise: discount,
          taxablePaise: taxable,
          gstRateBps: effectiveRateBps,
          cgstPaise: cgst,
          sgstPaise: sgst,
          igstPaise: igst,
          totalTaxPaise: totalLineTax,
          lineTotalPaise: lineTotal,
        ),
      );

      subtotalGross += gross;
      totalDiscount += discount;
      totalTaxable += taxable;
      totalCgst += cgst;
      totalSgst += sgst;
      totalIgst += igst;

      final bucket = summaryByRate.putIfAbsent(
        effectiveRateBps,
        () => _MutableTaxSummary(effectiveRateBps),
      );
      bucket.taxablePaise += taxable;
      bucket.cgstPaise += cgst;
      bucket.sgstPaise += sgst;
      bucket.igstPaise += igst;
      bucket.totalTaxPaise += totalLineTax;
    }

    final totalTax = totalCgst + totalSgst + totalIgst;
    final rawTotal = totalTaxable + totalTax;

    int grandTotal = rawTotal;
    int roundOff = 0;
    if (enableRoundOff) {
      final roundedRupees = _divRoundHalfUp(rawTotal, 100);
      grandTotal = roundedRupees * 100;
      roundOff = grandTotal - rawTotal;
    }

    final taxSummary = summaryByRate.values
        .map((b) => b.toImmutable())
        .toList()
      ..sort((a, b) => a.gstRateBps.compareTo(b.gstRateBps));

    return CalculatedInvoice(
      documentType: documentType,
      isInterState: isInterState,
      lines: calculatedLines,
      taxSummary: taxSummary,
      subtotalGrossPaise: subtotalGross,
      totalDiscountPaise: totalDiscount,
      totalTaxablePaise: totalTaxable,
      totalCgstPaise: totalCgst,
      totalSgstPaise: totalSgst,
      totalIgstPaise: totalIgst,
      totalTaxPaise: totalTax,
      rawTotalPaise: rawTotal,
      roundOffPaise: roundOff,
      grandTotalPaise: grandTotal,
    );
  }

  static int _divRoundHalfUp(int numerator, int denominator) {
    if (numerator >= 0) {
      return (numerator + (denominator ~/ 2)) ~/ denominator;
    }
    return -((-numerator + (denominator ~/ 2)) ~/ denominator);
  }
}

class _MutableTaxSummary {
  final int gstRateBps;
  int taxablePaise = 0;
  int cgstPaise = 0;
  int sgstPaise = 0;
  int igstPaise = 0;
  int totalTaxPaise = 0;

  _MutableTaxSummary(this.gstRateBps);

  TaxRateSummary toImmutable() => TaxRateSummary(
        gstRateBps: gstRateBps,
        taxablePaise: taxablePaise,
        cgstPaise: cgstPaise,
        sgstPaise: sgstPaise,
        igstPaise: igstPaise,
        totalTaxPaise: totalTaxPaise,
      );
}
