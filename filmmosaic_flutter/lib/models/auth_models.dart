class AuthUser {
  const AuthUser({required this.email, required this.roles});

  final String email;
  final List<String> roles;

  bool get isAdmin => roles.contains('Administrator');

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      email: (json['email'] ?? '').toString(),
      roles: ((json['roles'] ?? []) as List).map((role) => role.toString()).toList(),
    );
  }
}

class AuthResponse {
  const AuthResponse({required this.token, required this.user});

  final String token;
  final AuthUser user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: (json['token'] ?? '').toString(),
      user: AuthUser(
        email: (json['email'] ?? '').toString(),
        roles: ((json['roles'] ?? []) as List).map((role) => role.toString()).toList(),
      ),
    );
  }
}
