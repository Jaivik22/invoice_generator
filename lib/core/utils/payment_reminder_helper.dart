enum InvoiceDueStatus { paid, upcoming, dueToday, overdue }

/// Evaluates invoice due status and formats polite payment reminders.
class PaymentReminderHelper {
  PaymentReminderHelper._();

  static InvoiceDueStatus evaluateDueStatus({
    required bool isPaid,
    required String dueDateStr,
    DateTime? now,
  }) {
    if (isPaid) return InvoiceDueStatus.paid;

    final parsed = DateTime.tryParse(dueDateStr.trim());
    if (parsed == null) return InvoiceDueStatus.upcoming;

    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final dueDay = DateTime(parsed.year, parsed.month, parsed.day);

    if (dueDay.isBefore(today)) return InvoiceDueStatus.overdue;
    if (dueDay.isAtSameMomentAs(today)) return InvoiceDueStatus.dueToday;
    return InvoiceDueStatus.upcoming;
  }

  static String buildReminderMessage({
    required String clientName,
    required String businessName,
    required String invoiceNumber,
    required String dueDate,
    String? upiId,
  }) {
    final client = clientName.trim().isEmpty ? 'there' : clientName.trim();
    final sender =
        businessName.trim().isEmpty ? 'us' : businessName.trim();
    final inv =
        invoiceNumber.trim().isEmpty ? 'your invoice' : '#${invoiceNumber.trim()}';
    final duePart =
        dueDate.trim().isEmpty ? '' : ' (Due: ${dueDate.trim()})';
    final upiPart = (upiId != null && upiId.trim().isNotEmpty)
        ? '\nYou can pay easily via UPI: ${upiId.trim()}'
        : '';

    return 'Hi $client,\n'
        'This is a gentle payment reminder for Invoice $inv$duePart from $sender.$upiPart\n'
        'Please let us know once completed. Thank you!';
  }
}
