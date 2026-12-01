class ApiUser {
  const ApiUser({
    required this.name,
    required this.email,
    required this.phone,
    required this.company,
  });

  final String name;
  final String email;
  final String phone;
  final String company;

  factory ApiUser.fromJson(Map<String, dynamic> json) {
    final companyData = json['company'];
    return ApiUser(
      name: json['name']?.toString() ?? 'Unknown user',
      email: json['email']?.toString() ?? 'No email',
      phone: json['phone']?.toString() ?? 'No phone',
      company: companyData is Map<String, dynamic>
          ? companyData['name']?.toString() ?? 'No company'
          : 'No company',
    );
  }
}
