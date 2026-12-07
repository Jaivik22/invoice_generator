import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_generator/features/invoice/data/invoice_pdf_builder.dart';
import 'package:invoice_generator/features/invoice/domain/invoice_template.dart';

void main() {
  // Minimal valid 1x1 transparent PNG
  final samplePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  test('All 5 invoice templates generate valid PDF bytes (with signature & stamp)', () async {
    final payload = InvoicePdfPayload(
      businessName: 'Acme Studio',
      businessAddress: '123 MG Road, Bengaluru',
      businessEmail: 'hello@acmestudio.in',
      businessPhone: '+91 98765 43210',
      businessGstin: '29ABCDE1234F1Z5',
      clientName: 'Rohan Sharma',
      clientCompany: 'Sharma Traders',
      clientAddress: 'Mumbai, MH',
      clientEmail: 'rohan@sharmatraders.in',
      invoiceNumber: 'INV-001',
      issueDate: '2026-12-07',
      dueDate: '2026-12-21',
      currencySymbol: 'Rs.',
      taxPercentage: 18.0,
      discountPercentage: 5.0,
      items: const [
        InvoicePdfLineItem(
          description: 'UI/UX Design',
          quantity: 2,
          price: 1500.0,
        ),
      ],
      notes: 'UPI ID: acme@upi\nThank you for your business.',
      signatureBytes: samplePng,
      stampBytes: samplePng,
    );

    for (final template in InvoiceTemplateType.values) {
      final bytes = await InvoicePdfBuilder.build(payload, template);
      expect(bytes, isNotEmpty, reason: '${template.name} failed to produce bytes');
    }
  });
}
