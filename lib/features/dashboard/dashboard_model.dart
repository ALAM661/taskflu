class ContractModel {
  final String id;
  final String name;
  final String reference;
  final String type;
  final String status;

  const ContractModel({
    required this.id,
    required this.name,
    required this.reference,
    required this.type,
    required this.status,
  });

  factory ContractModel.fromJson(Map<String, dynamic> json) {
    return ContractModel(
      id: json['id'].toString(),
      name: json['name'] as String,
      reference: json['reference'] as String,
      type: json['type'] as String,
      status: json['status'] as String,
    );
  }
}

class DashboardModel {
  final String firstName;
  final String lastName;
  final int contractsCount;
  final int quotesCount;
  final int documentsCount;
  final List<ContractModel> contracts;

  const DashboardModel({
    required this.firstName,
    required this.lastName,
    required this.contractsCount,
    required this.quotesCount,
    required this.documentsCount,
    required this.contracts,
  });

  String get initials {
    return [firstName, lastName]
        .where((name) => name.trim().isNotEmpty)
        .map((name) => name.trim()[0].toUpperCase())
        .join();
  }

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    return DashboardModel(
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      contractsCount: json['contracts_count'] as int,
      quotesCount: json['quotes_count'] as int,
      documentsCount: json['documents_count'] as int,
      contracts: (json['contracts'] as List)
          .map(
            (item) =>
                ContractModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }
}
