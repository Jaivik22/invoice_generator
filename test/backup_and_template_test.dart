import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_generator/model/invoice_info.dart';
import 'package:invoice_generator/services/backup_service.dart';

void main() {
  test('BackupService.exportInvoicesCsv formats header and escapes quotes', () {
    final inv = InvoiceInfo(
      businessName: 'Biz',
      businessAddress: 'Addr',
      clientEmail: 'rahul@example.com',
      yourName: 'Owner',
      companyCityStateZip: 'Mumbai',
      companyCountry: 'IN',
      clientCompany: 'Rahul "Tech" Co',
      clientCityStateZip: 'Pune',
      clientCountry: 'IN',
      invoiceNumber: 'INV-001',
      invoiceDate: '2026-12-08',
      dueDate: '2026-12-15',
      currency: '₹',
      taxPercentage: 18.0,
      taxId: '27ABCDE1234F1Z5',
    );

    final csv = BackupService.exportInvoicesCsv([inv]);
    final lines = csv.trim().split('\n');
    expect(lines.length, 2);
    expect(lines.first, 'Invoice Number,Date,Due Date,Client,Email,Currency,GST %,Tax ID');
    expect(lines.last, '"INV-001","2026-12-08","2026-12-15","Rahul ""Tech"" Co","rahul@example.com","₹","18.0","27ABCDE1234F1Z5"');
  });
}
