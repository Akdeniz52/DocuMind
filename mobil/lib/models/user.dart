/// Authenticated user profile returned by `/api/auth/me` and the login/register
/// responses (nested under `user`).
class User {
  const User({
    required this.id,
    required this.email,
    required this.fullName,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final String createdAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'fullName': fullName,
        'createdAt': createdAt,
      };
}
