import 'api_client.dart';

class UserProfile {
  const UserProfile({
    required this.email,
    required this.roles,
    required this.subscriptionTier,
    this.displayName,
  });

  final String email;
  final String? displayName;
  final List<String> roles;
  final String subscriptionTier;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      email: '${json['email'] ?? ''}',
      displayName: json['displayName']?.toString(),
      roles: ((json['roles'] ?? []) as List).map((role) => role.toString()).toList(),
      subscriptionTier: '${json['subscriptionTier'] ?? 'Free'}',
    );
  }
}

class ProfileService {
  ProfileService(this.apiClient);

  final ApiClient apiClient;

  Future<UserProfile> getProfile() async {
    final json = await apiClient.getJson('/api/profile');

    return UserProfile.fromJson(Map<String, dynamic>.from(json));
  }

  Future<void> updateDisplayName(String? displayName) async {
    await apiClient.putJson('/api/profile', {
      'displayName': displayName,
    });
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await apiClient.postJson('/api/profile/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }
}
