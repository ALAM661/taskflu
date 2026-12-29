import 'package:carrez_connect/features/payments/models/payment_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('payment summary and installment rows parse API values', () {
    final payment = PaymentTransaction.fromJson({
      'id': 42,
      'contract_reference': 'CRM-AUTO-100',
      'contract_label': 'Assurance automobile',
      'payment_type': 'installment',
      'installment_number': 2,
      'installment_count': 4,
      'amount': '35.50',
      'currency': 'EUR',
      'status': 'pending',
      'due_at': '2026-12-20T10:00:00+00:00',
      'receipt_available': false,
    });
    final summary = PaymentSummary.fromJson({
      'total_paid': '100.00',
      'total_refunded': 0,
      'remaining': 35.5,
      'next_due': {'id': payment.id, 'amount': payment.amount},
      'overdue_count': '1',
      'installment_count': 4,
      'payment_count': 5,
      'crm_connected': true,
    });

    expect(payment.isInstallment, isTrue);
    expect(payment.canPay, isTrue);
    expect(payment.installmentNumber, 2);
    expect(payment.amount, 35.5);
    expect(summary.totalPaid, 100);
    expect(summary.remaining, 35.5);
    expect(summary.overdueCount, 1);
    expect(summary.crmConnected, isTrue);
    expect(summary.nextDue?.id, 42);
  });

  test('missing CRM data stays unavailable instead of becoming zero amounts', () {
    final summary = PaymentSummary.fromJson({
      'crm_connected': false,
      'total_paid': null,
      'total_refunded': null,
      'remaining': null,
      'payment_count': 0,
    });

    expect(summary.crmConnected, isFalse);
    expect(summary.totalPaid, isNull);
    expect(summary.totalRefunded, isNull);
    expect(summary.remaining, isNull);
    expect(summary.paymentCount, 0);
  });

  test('paid and refunded rows are not presented as payable', () {
    final paid = PaymentTransaction.fromJson({'id': 1, 'status': 'paid'});
    final refunded = PaymentTransaction.fromJson({'id': 2, 'status': 'refunded'});
    final unavailable = PaymentTransaction.fromJson({'id': 3, 'status': 'pending'});

    expect(paid.canPay, isFalse);
    expect(refunded.canPay, isFalse);
    expect(unavailable.amount, isNull);
    expect(unavailable.canPay, isFalse);
  });
}
