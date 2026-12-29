class PaymentSummary {
  const PaymentSummary({
    required this.totalPaid,
    required this.totalRefunded,
    required this.remaining,
    required this.nextDue,
    required this.overdueCount,
    required this.installmentCount,
    required this.paymentCount,
    required this.isDemo,
    required this.demoAvailable,
  });

  final double totalPaid;
  final double totalRefunded;
  final double remaining;
  final PaymentTransaction? nextDue;
  final int overdueCount;
  final int installmentCount;
  final int paymentCount;
  final bool isDemo;
  final bool demoAvailable;

  factory PaymentSummary.fromJson(Map<String, dynamic> json) {
    final nextDueJson = json['next_due'];

    return PaymentSummary(
      totalPaid: _asDouble(json['total_paid']),
      totalRefunded: _asDouble(json['total_refunded']),
      remaining: _asDouble(json['remaining']),
      nextDue: nextDueJson is Map
          ? PaymentTransaction.fromJson(Map<String, dynamic>.from(nextDueJson))
          : null,
      overdueCount: _asInt(json['overdue_count']),
      installmentCount: _asInt(json['installment_count']),
      paymentCount: _asInt(json['payment_count']),
      isDemo: json['is_demo'] == true,
      demoAvailable: json['demo_available'] == true,
    );
  }
}

class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.contractReference,
    required this.contractLabel,
    required this.paymentType,
    required this.installmentNumber,
    required this.installmentCount,
    required this.amount,
    required this.currency,
    required this.status,
    required this.dueAt,
    required this.paidAt,
    required this.createdAt,
    required this.receiptAvailable,
    required this.isDemo,
  });

  final int id;
  final String contractReference;
  final String contractLabel;
  final String paymentType;
  final int? installmentNumber;
  final int? installmentCount;
  final double amount;
  final String currency;
  final String status;
  final DateTime? dueAt;
  final DateTime? paidAt;
  final DateTime? createdAt;
  final bool receiptAvailable;
  final bool isDemo;

  bool get isInstallment => paymentType == 'installment';

  bool get canPay => const {'pending', 'overdue', 'failed'}.contains(status);

  factory PaymentTransaction.fromJson(Map<String, dynamic> json) {
    return PaymentTransaction(
      id: _asInt(json['id']),
      contractReference: json['contract_reference']?.toString() ?? '',
      contractLabel: json['contract_label']?.toString() ?? 'Contrat',
      paymentType: json['payment_type']?.toString() ?? 'classic',
      installmentNumber: json['installment_number'] == null
          ? null
          : _asInt(json['installment_number']),
      installmentCount: json['installment_count'] == null
          ? null
          : _asInt(json['installment_count']),
      amount: _asDouble(json['amount']),
      currency: json['currency']?.toString() ?? 'EUR',
      status: json['status']?.toString() ?? 'pending',
      dueAt: _asDate(json['due_at']),
      paidAt: _asDate(json['paid_at']),
      createdAt: _asDate(json['created_at']),
      receiptAvailable: json['receipt_available'] == true,
      isDemo: json['is_demo'] == true,
    );
  }
}

class PaymentContract {
  const PaymentContract({
    required this.reference,
    required this.label,
  });

  final String reference;
  final String label;

  factory PaymentContract.fromJson(Map<String, dynamic> json) {
    return PaymentContract(
      reference: json['contract_reference']?.toString() ?? '',
      label: json['contract_label']?.toString() ?? '',
    );
  }
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _asInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _asDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
