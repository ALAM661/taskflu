class ProfileModel {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String address;
  final String reference;

  const ProfileModel({
    required this.firstName,
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.reference = '',
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final names = fullName.split(' ').where((name) => name.isNotEmpty);

    return names.take(2).map((name) => name[0].toUpperCase()).join();
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
    );
  }
}
