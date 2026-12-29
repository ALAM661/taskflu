class ContractDocument {
  final String id;
  final String name;
  final String type;

  const ContractDocument({
    required this.id,
    required this.name,
    required this.type,
  });

  factory ContractDocument.fromJson(Map<String, dynamic> json) {
    return ContractDocument(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
    );
  }
}

class InsuranceContract {
  final String id;
  final String reference;
  final String name;
  final String type;
  final String status;
  final String company;
  final String formula;
  final String startDate;
  final String endDate;
  final double? premium;
  final String currency;
  final String paymentFrequency;
  final List<String> guarantees;
  final List<ContractDocument> documents;

  const InsuranceContract({
    required this.id,
    required this.reference,
    required this.name,
    required this.type,
    required this.status,
    required this.company,
    required this.formula,
    required this.startDate,
    required this.endDate,
    required this.premium,
    required this.currency,
    required this.paymentFrequency,
    required this.guarantees,
    required this.documents,
  });

  bool get isActive => status.trim().toLowerCase() == 'actif';

  bool get isPending => status.trim().toLowerCase() == 'en attente';

  bool get isCancelled => status.trim().toLowerCase() == 'résilié';

  factory InsuranceContract.fromJson(Map<String, dynamic> json) {
    return InsuranceContract(
      id: json['id'].toString(),
      reference: json['reference']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      company: json['company']?.toString() ?? '',
      formula: json['formula']?.toString() ?? '',
      startDate: json['start_date']?.toString() ?? '',
      endDate: json['end_date']?.toString() ?? '',
      premium: double.tryParse(json['premium']?.toString() ?? ''),
      currency: json['currency']?.toString() ?? '',
      paymentFrequency: json['payment_frequency']?.toString() ?? '',
      guarantees: (json['guarantees'] as List? ?? [])
          .map((item) => item.toString())
          .toList(),
      documents: (json['documents'] as List? ?? [])
          .map(
            (item) => ContractDocument.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }
}
