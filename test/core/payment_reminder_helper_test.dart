import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_generator/core/utils/payment_reminder_helper.dart';

void main() {
  group('PaymentReminderHelper.evaluateDueStatus', () {
    final now = DateTime(2026, 12, 7, 15, 0);

    test('returns paid when isPaid is true regardless of due date', () {
      expect(
        PaymentReminderHelper.evaluateDueStatus(
          isPaid: true,
          dueDateStr: '2026-11-01',
          now: now,
        ),
        InvoiceDueStatus.paid,
      );
    });

    test('returns overdue when unpaid and dueDate is before today', () {
      expect(
        PaymentReminderHelper.evaluateDueStatus(
          isPaid: false,
          dueDateStr: '2026-12-06',
          now: now,
        ),
        InvoiceDueStatus.overdue,
      );
    });

    test('returns dueToday when unpaid and dueDate is today', () {
      expect(
        PaymentReminderHelper.evaluateDueStatus(
          isPaid: false,
          dueDateStr: '2026-12-07',
          now: now,
        ),
        InvoiceDueStatus.dueToday,
      );
    });

    test('returns upcoming when unpaid and dueDate is in the future or invalid', () {
      expect(
        PaymentReminderHelper.evaluateDueStatus(
          isPaid: false,
          dueDateStr: '2026-12-15',
          now: now,
        ),
        InvoiceDueStatus.upcoming,
      );
      expect(
        PaymentReminderHelper.evaluateDueStatus(
          isPaid: false,
          dueDateStr: '',
          now: now,
        ),
        InvoiceDueStatus.upcoming,
      );
    });
  });

  group('PaymentReminderHelper.buildReminderMessage', () {
    test('formats polite message with UPI ID when provided', () {
      final msg = PaymentReminderHelper.buildReminderMessage(
        clientName: 'Sharma Traders',
        businessName: 'Apex Studio',
        invoiceNumber: 'INV-101',
        dueDate: '2026-12-07',
        upiId: 'apex@upi',
      );
      expect(msg, contains('Sharma Traders'));
      expect(msg, contains('#INV-101'));
      expect(msg, contains('2026-12-07'));
      expect(msg, contains('Apex Studio'));
      expect(msg, contains('UPI: apex@upi'));
    });

    test('omits UPI line when upiId is empty', () {
      final msg = PaymentReminderHelper.buildReminderMessage(
        clientName: 'Sharma Traders',
        businessName: 'Apex Studio',
        invoiceNumber: 'INV-101',
        dueDate: '2026-12-07',
        upiId: '',
      );
      expect(msg, isNot(contains('UPI:')));
    });
  });
}
