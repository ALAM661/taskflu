class AccountModel {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String contractNumber;

  const AccountModel({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.contractNumber,
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    return [firstName, lastName]
        .where((name) => name.trim().isNotEmpty)
        .map((name) => name.trim()[0].toUpperCase())
        .join();
  }

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      contractNumber: json['contract_number'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'contract_number': contractNumber,
    };
  }
}
