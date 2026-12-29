class AdvisorContact {
  final String fullName;
  final String email;
  final String phone;
  final String whatsapp;
  final String environment;

  const AdvisorContact({
    required this.fullName,
    this.email = '',
    this.phone = '',
    this.whatsapp = '',
    this.environment = '',
  });

  factory AdvisorContact.fromJson(Map<String, dynamic> json) {
    return AdvisorContact(
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      whatsapp: json['whatsapp']?.toString() ?? '',
      environment: json['environment']?.toString() ?? '',
    );
  }
}

class AdvisorContactResult {
  final AdvisorContact? advisor;
  final String status;
  final String environment;

  const AdvisorContactResult({
    required this.advisor,
    required this.status,
    required this.environment,
  });

  factory AdvisorContactResult.fromJson(Map<String, dynamic> json) {
    final advisorJson = json['advisor'];
    return AdvisorContactResult(
      advisor: advisorJson is Map
          ? AdvisorContact.fromJson(Map<String, dynamic>.from(advisorJson))
          : null,
      status: json['status']?.toString() ?? 'unlinked',
      environment: json['environment']?.toString() ?? '',
    );
  }
}
