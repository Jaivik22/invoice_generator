import 'dart:convert';
import '../features/customer/domain/customer.dart';
import '../features/invoice/domain/invoice_record.dart';
import '../features/item/domain/catalog_item.dart';

/// Snapshot of user data for local JSON backup and restore.
class BackupPayload {
  final int schemaVersion;
  final DateTime exportedAt;
  final List<Customer> customers;
  final List<CatalogItem> items;
  final List<InvoiceRecord> invoices;

  const BackupPayload({
    this.schemaVersion = 1,
    required this.exportedAt,
    required this.customers,
    required this.items,
    required this.invoices,
  });

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'exportedAt': exportedAt.toIso8601String(),
        'customers': customers.map((c) => c.toJson()).toList(),
        'items': items.map((i) => i.toJson()).toList(),
        'invoices': invoices.map((inv) => inv.toJson()).toList(),
      };

  factory BackupPayload.fromJson(Map<String, dynamic> json) => BackupPayload(
        schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
        exportedAt: DateTime.parse(json['exportedAt'] as String),
        customers: ((json['customers'] as List<dynamic>?) ?? [])
            .map((e) => Customer.fromJson(e as Map<String, dynamic>))
            .toList(),
        items: ((json['items'] as List<dynamic>?) ?? [])
            .map((e) => CatalogItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        invoices: ((json['invoices'] as List<dynamic>?) ?? [])
            .map((e) => InvoiceRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class BackupService {
  BackupService._();

  static String exportJson(BackupPayload payload) =>
      const JsonEncoder.withIndent('  ').convert(payload.toJson());

  static BackupPayload importJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return BackupPayload.fromJson(decoded);
  }

  static String exportInvoicesCsv(List<dynamic> invoices) {
    String esc(Object? v) {
      final s = (v ?? '').toString().replaceAll('"', '""');
      return '"$s"';
    }

    final buf = StringBuffer()
      ..writeln('Invoice Number,Date,Due Date,Client,Email,Currency,GST %,Tax ID');
    for (final inv in invoices) {
      buf.writeln([
        esc(inv.invoiceNumber),
        esc(inv.invoiceDate),
        esc(inv.dueDate),
        esc(inv.clientCompany),
        esc(inv.clientEmail),
        esc(inv.currency),
        esc(inv.taxPercentage),
        esc(inv.taxId),
      ].join(','));
    }
    return buf.toString();
  }
}
