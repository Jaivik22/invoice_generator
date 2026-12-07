import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_generator/core/calculation/invoice_calculator.dart';
import 'package:invoice_generator/core/india/invoice_numbering.dart';
import 'package:invoice_generator/core/india/upi_qr_helper.dart';
import 'package:invoice_generator/core/localization/app_strings.dart';
import 'package:invoice_generator/features/customer/domain/customer.dart';
import 'package:invoice_generator/features/invoice/domain/invoice_record.dart';
import 'package:invoice_generator/features/item/domain/catalog_item.dart';
import 'package:invoice_generator/services/backup_service.dart';
import 'package:invoice_generator/services/whatsapp_share_helper.dart';

void main() {
  group('InvoiceNumbering', () {
    test('computes Indian financial year (Apr-Mar)', () {
      expect(InvoiceNumbering.financialYear(DateTime(2026, 4, 1)), '2026-27');
      expect(InvoiceNumbering.financialYear(DateTime(2027, 3, 31)), '2026-27');
      expect(InvoiceNumbering.financialYear(DateTime(2026, 3, 31)), '2025-26');
    });

    test('formats sequential numbers per document type', () {
      expect(
        InvoiceNumbering.format(
          type: DocumentType.taxInvoice,
          sequenceNumber: 1,
          date: DateTime(2026, 12, 5),
        ),
        'INV/2026-27/0001',
      );
      expect(
        InvoiceNumbering.format(
          type: DocumentType.billOfSupply,
          sequenceNumber: 42,
          date: DateTime(2026, 12, 5),
        ),
        'BOS/2026-27/0042',
      );
      expect(
        InvoiceNumbering.format(
          type: DocumentType.quotation,
          sequenceNumber: 7,
          date: DateTime(2026, 12, 5),
        ),
        'QUO/2026-27/0007',
      );
    });
  });

  group('UpiQrHelper', () {
    test('builds valid UPI payment URI', () {
      final uri = UpiQrHelper.buildPaymentUri(
        upiId: 'merchant@upi',
        payeeName: 'Sharma Traders',
        amountPaise: 125050,
        invoiceNumber: 'INV/2026-27/0001',
      );
      expect(uri, isNotNull);
      expect(uri, contains('upi://pay'));
      expect(uri, contains('pa=merchant%40upi'));
      expect(uri, contains('am=1250.50'));
      expect(uri, contains('cu=INR'));
    });

    test('returns null when UPI ID is empty', () {
      expect(
        UpiQrHelper.buildPaymentUri(upiId: '  ', payeeName: 'Test'),
        isNull,
      );
    });
  });

  group('BackupService', () {
    test('round-trips customers, items, and invoices via JSON', () {
      final payload = BackupPayload(
        exportedAt: DateTime(2026, 12, 5, 11, 0),
        customers: const [
          Customer(id: 'c1', name: 'Ramesh', stateCode: '27'),
        ],
        items: const [
          CatalogItem(id: 'i1', name: 'Consulting', ratePaise: 500000),
        ],
        invoices: [
          InvoiceRecord(
            id: 'inv1',
            invoiceNumber: 'INV/2026-27/0001',
            documentType: DocumentType.taxInvoice,
            status: InvoiceStatus.sent,
            issueDate: DateTime(2026, 12, 5),
            dueDate: DateTime(2026, 12, 19),
            customerId: 'c1',
            customerName: 'Ramesh',
            placeOfSupplyStateCode: '27',
            grandTotalPaise: 590000,
            partialPaidPaise: 100000,
          ),
        ],
      );

      final json = BackupService.exportJson(payload);
      final restored = BackupService.importJson(json);

      expect(restored.customers.length, 1);
      expect(restored.customers.first.name, 'Ramesh');
      expect(restored.items.first.ratePaise, 500000);
      expect(restored.invoices.first.balanceDuePaise, 490000);
    });
  });

  group('AppStrings & WhatsAppShareHelper', () {
    test('provides English and Hindi labels', () {
      expect(const AppStrings(AppLanguage.en).newInvoice, 'New Invoice');
      expect(const AppStrings(AppLanguage.hi).newInvoice, 'नया बिल बनाएं');
    });

    test('formats WhatsApp invoice message', () {
      final msg = WhatsAppShareHelper.buildInvoiceMessage(
        businessName: 'Sharma Traders',
        customerName: 'Ramesh',
        invoiceNumber: 'INV/2026-27/0001',
        grandTotalPaise: 12345600,
        upiId: 'sharma@upi',
      );
      expect(msg, contains('INV/2026-27/0001'));
      expect(msg, contains('₹1,23,456.00'));
      expect(msg, contains('sharma@upi'));
    });
  });
}
