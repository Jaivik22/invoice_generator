import '../../../core/calculation/invoice_calculator.dart';

enum InvoiceStatus { draft, sent, paid, overdue }

/// Persisted invoice record storing calculated totals so preset changes never
/// mutate historical invoices.
class InvoiceRecord {
  final String id;
  final String invoiceNumber;
  final DocumentType documentType;
  final InvoiceStatus status;
  final DateTime issueDate;
  final DateTime dueDate;
  final String customerId;
  final String customerName;
  final String placeOfSupplyStateCode;
  final int grandTotalPaise;
  final int partialPaidPaise;
  final String notes;
  final String terms;

  const InvoiceRecord({
    required this.id,
    required this.invoiceNumber,
    required this.documentType,
    this.status = InvoiceStatus.draft,
    required this.issueDate,
    required this.dueDate,
    required this.customerId,
    required this.customerName,
    required this.placeOfSupplyStateCode,
    required this.grandTotalPaise,
    this.partialPaidPaise = 0,
    this.notes = '',
    this.terms = '',
  });

  int get balanceDuePaise {
    final due = grandTotalPaise - partialPaidPaise;
    return due < 0 ? 0 : due;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoiceNumber': invoiceNumber,
        'documentType': documentType.name,
        'status': status.name,
        'issueDate': issueDate.toIso8601String(),
        'dueDate': dueDate.toIso8601String(),
        'customerId': customerId,
        'customerName': customerName,
        'placeOfSupplyStateCode': placeOfSupplyStateCode,
        'grandTotalPaise': grandTotalPaise,
        'partialPaidPaise': partialPaidPaise,
        'notes': notes,
        'terms': terms,
      };

  factory InvoiceRecord.fromJson(Map<String, dynamic> json) => InvoiceRecord(
        id: json['id'] as String,
        invoiceNumber: json['invoiceNumber'] as String,
        documentType: DocumentType.values.byName(
          (json['documentType'] as String?) ?? DocumentType.taxInvoice.name,
        ),
        status: InvoiceStatus.values.byName(
          (json['status'] as String?) ?? InvoiceStatus.draft.name,
        ),
        issueDate: DateTime.parse(json['issueDate'] as String),
        dueDate: DateTime.parse(json['dueDate'] as String),
        customerId: (json['customerId'] as String?) ?? '',
        customerName: (json['customerName'] as String?) ?? '',
        placeOfSupplyStateCode:
            (json['placeOfSupplyStateCode'] as String?) ?? '27',
        grandTotalPaise: (json['grandTotalPaise'] as num).toInt(),
        partialPaidPaise: (json['partialPaidPaise'] as num?)?.toInt() ?? 0,
        notes: (json['notes'] as String?) ?? '',
        terms: (json['terms'] as String?) ?? '',
      );
}
