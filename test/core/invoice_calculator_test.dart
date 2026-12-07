import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_generator/core/calculation/invoice_calculator.dart';
import 'package:invoice_generator/core/india/gst_state_codes.dart';
import 'package:invoice_generator/core/india/gstin_validator.dart';
import 'package:invoice_generator/core/india/indian_number_format.dart';

void main() {
  group('GstStateCodes & GstinValidator', () {
    test('derives state from valid GSTIN', () {
      expect(GstStateCodes.stateCodeFromGstin('27AAPFU0939F1ZV'), '27');
      expect(
        GstStateCodes.stateNameFromGstin('27AAPFU0939F1ZV'),
        'Maharashtra',
      );
    });

    test('validates GSTIN format and checksum', () {
      expect(GstinValidator.validate('27AAPFU0939F1ZV'), isNull);
      expect(GstinValidator.validate('27AAPFU0939F1ZA'), isNotNull);
      expect(GstinValidator.validate('INVALID'), isNotNull);
      expect(GstinValidator.validate('', allowEmpty: true), isNull);
      expect(GstinValidator.validate('', allowEmpty: false), isNotNull);
    });
  });

  group('IndianNumberFormat', () {
    test('formats paise in Indian lakh/crore grouping', () {
      expect(IndianNumberFormat.formatPaise(123456700), '₹12,34,567.00');
      expect(IndianNumberFormat.formatPaise(99950), '₹999.50');
      expect(IndianNumberFormat.formatPaise(0), '₹0.00');
    });

    test('converts paise to English and Hindi words', () {
      expect(
        IndianNumberFormat.paiseToEnglishWords(12345678),
        'One Lakh Twenty Three Thousand Four Hundred Fifty Six Rupees and Seventy Eight Paise Only',
      );
      expect(
        IndianNumberFormat.paiseToHindiWords(10000000),
        'एक लाख रुपये मात्र',
      );
    });
  });

  group('InvoiceCalculator', () {
    test('handles fractional quantity and percent discount', () {
      final result = InvoiceCalculator.calculate(
        items: const [
          InvoiceLineInput(
            name: 'Fabric',
            quantityMillis: 1500, // 1.5
            ratePaise: 20000, // ₹200.00
            discountType: DiscountType.percent,
            discountValue: 1000, // 10%
            gstRateBps: 500, // 5%
          ),
        ],
        documentType: DocumentType.taxInvoice,
        businessStateCode: '27',
        placeOfSupplyStateCode: '27',
      );

      // Gross: 1.5 * 200 = 300.00 (30000 paise)
      // Discount: 10% = 30.00 (3000 paise)
      // Taxable: 270.00 (27000 paise)
      // Tax 5%: 13.50 (1350 paise) -> CGST 675 + SGST 675
      // Raw total: 283.50 (28350 paise) -> round-off +50 -> Grand total 28400
      expect(result.isInterState, isFalse);
      expect(result.subtotalGrossPaise, 30000);
      expect(result.totalDiscountPaise, 3000);
      expect(result.totalTaxablePaise, 27000);
      expect(result.totalCgstPaise, 675);
      expect(result.totalSgstPaise, 675);
      expect(result.totalIgstPaise, 0);
      expect(result.roundOffPaise, 50);
      expect(result.grandTotalPaise, 28400);
    });

    test('clamps flat discount above gross to gross (taxable = 0)', () {
      final result = InvoiceCalculator.calculate(
        items: const [
          InvoiceLineInput(
            name: 'Item',
            quantityMillis: 1000,
            ratePaise: 10000,
            discountType: DiscountType.flatPaise,
            discountValue: 15000,
            gstRateBps: 1800,
          ),
        ],
        documentType: DocumentType.taxInvoice,
        businessStateCode: '27',
        placeOfSupplyStateCode: '27',
      );

      expect(result.totalDiscountPaise, 10000);
      expect(result.totalTaxablePaise, 0);
      expect(result.grandTotalPaise, 0);
    });

    test('splits odd paise CGST/SGST without losing 1 paise', () {
      final result = InvoiceCalculator.calculate(
        items: const [
          InvoiceLineInput(
            name: 'Odd Tax',
            quantityMillis: 1000,
            ratePaise: 1000, // ₹10.00
            gstRateBps: 500, // 5% = 50 paise? Let's use 1010 * 5% = 50.5 -> 51 paise
          ),
          InvoiceLineInput(
            name: 'Odd Tax 2',
            quantityMillis: 1000,
            ratePaise: 1020, // ₹10.20 * 5% = 51 paise
            gstRateBps: 500,
          ),
        ],
        documentType: DocumentType.taxInvoice,
        businessStateCode: '27',
        placeOfSupplyStateCode: '27',
        enableRoundOff: false,
      );

      // Line 2 tax = 51 paise -> CGST 25, SGST 26
      expect(result.lines[1].totalTaxPaise, 51);
      expect(result.lines[1].cgstPaise, 25);
      expect(result.lines[1].sgstPaise, 26);
      expect(
        result.totalCgstPaise + result.totalSgstPaise,
        result.totalTaxPaise,
      );
    });

    test('uses IGST for inter-state supply and mixed tax rates', () {
      final result = InvoiceCalculator.calculate(
        items: const [
          InvoiceLineInput(
            name: 'Service A',
            quantityMillis: 1000,
            ratePaise: 100000, // ₹1000
            gstRateBps: 1800, // 18% -> ₹180
          ),
          InvoiceLineInput(
            name: 'Goods B',
            quantityMillis: 2000,
            ratePaise: 50000, // ₹500 * 2 = ₹1000
            gstRateBps: 1200, // 12% -> ₹120
          ),
        ],
        documentType: DocumentType.taxInvoice,
        businessStateCode: '27',
        placeOfSupplyStateCode: '29',
      );

      expect(result.isInterState, isTrue);
      expect(result.totalCgstPaise, 0);
      expect(result.totalSgstPaise, 0);
      expect(result.totalIgstPaise, 30000);
      expect(result.taxSummary.length, 2);
      expect(result.grandTotalPaise, 230000);
    });

    test('Bill of Supply (composition) forces zero tax', () {
      final result = InvoiceCalculator.calculate(
        items: const [
          InvoiceLineInput(
            name: 'Composition Item',
            quantityMillis: 1000,
            ratePaise: 50000,
            gstRateBps: 1800,
          ),
        ],
        documentType: DocumentType.billOfSupply,
        businessStateCode: '27',
        placeOfSupplyStateCode: '27',
      );

      expect(result.totalTaxPaise, 0);
      expect(result.grandTotalPaise, 50000);
    });

    test('handles very large amounts (crores) accurately', () {
      final result = InvoiceCalculator.calculate(
        items: const [
          InvoiceLineInput(
            name: 'Enterprise Contract',
            quantityMillis: 1000,
            ratePaise: 1000000000, // ₹1,00,00,000 (1 Crore)
            gstRateBps: 1800,
          ),
        ],
        documentType: DocumentType.taxInvoice,
        businessStateCode: '07',
        placeOfSupplyStateCode: '07',
      );

      expect(result.totalTaxablePaise, 1000000000);
      expect(result.totalCgstPaise, 90000000);
      expect(result.totalSgstPaise, 90000000);
      expect(result.grandTotalPaise, 1180000000);
    });
  });
}
