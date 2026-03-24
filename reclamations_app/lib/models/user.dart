class User {
  final int id;
  final String email;
  final String fullName;
  final String role;
  final String service;

  User({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.service,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'] ?? '',
      fullName: json['full_name'] ?? json['email'] ?? '',
      role: json['role'] ?? 'CITOYEN',
      service: json['service'] ?? '',
    );
  }

  bool get isAdmin => role == 'ADMIN';
  bool get isTechnicien => role == 'TECHNICIEN';
  bool get isCitoyen => role == 'CITOYEN';
}
