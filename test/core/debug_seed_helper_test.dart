import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_generator/core/debug/debug_seed_helper.dart';
import 'package:invoice_generator/features/invoice/data/invoice_pdf_builder.dart';
import 'package:invoice_generator/features/invoice/domain/invoice_template.dart';

void main() {
  test('buildSampleInvoices creates 18 invoices with repeat and distinct clients', () {
    final samples = buildSampleInvoices();
    expect(samples.length, 18);

    final uniqueClients = samples.values.map((e) => e.clientCompany).toSet();
    expect(uniqueClients.length, lessThan(samples.length));
    expect(uniqueClients.length, greaterThanOrEqualTo(10));
  });

  test('All 4 debug scenarios generate valid PDFs across all 5 templates', () async {
    expect(kDebugInvoiceScenarios.length, 4);

    for (final s in kDebugInvoiceScenarios) {
      final payload = InvoicePdfPayload(
        businessName: s.businessName,
        businessAddress: s.businessAddress,
        businessEmail: s.businessEmail,
        businessPhone: s.businessPhone,
        businessGstin: s.taxId,
        clientName: '',
        clientCompany: s.clientCompany,
        clientAddress: s.clientCityStateZip,
        clientEmail: s.clientEmail,
        invoiceNumber: s.invoiceNumber,
        issueDate: '2026-12-07',
        dueDate: '2026-12-21',
        currencySymbol: s.currency,
        taxPercentage: s.taxPercentage,
        discountPercentage: s.discountPercentage,
        items: s.items
            .map(
              (item) => InvoicePdfLineItem(
                description: item['description'] as String,
                quantity: (item['quantity'] as num).toDouble(),
                price: (item['price'] as num).toDouble(),
              ),
            )
            .toList(),
        notes: [
          if (s.upiId.isNotEmpty) 'UPI ID: ${s.upiId}',
          if (s.notes.isNotEmpty) s.notes,
        ].join('\n'),
      );

      for (final template in InvoiceTemplateType.values) {
        final bytes = await InvoicePdfBuilder.build(payload, template);
        expect(
          bytes,
          isNotEmpty,
          reason: '${s.id} failed for ${template.name}',
        );
      }
    }
  });
}
