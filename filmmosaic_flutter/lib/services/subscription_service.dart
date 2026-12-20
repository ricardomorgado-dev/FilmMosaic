import 'api_client.dart';

class SubscriptionService {
  SubscriptionService(this.apiClient);

  final ApiClient apiClient;

  Future<String> getMySubscriptionTier() async {
    final json = await apiClient.getJson('/api/subscriptions/me');

    return '${json['tier'] ?? 'Free'}';
  }

  Future<void> updateMySubscriptionTier(String tier) async {
    await apiClient.putJson('/api/subscriptions/me', {
      'tier': tier,
    });
  }

  Future<void> setUserSubscription({
    required String email,
    required String tier,
  }) async {
    await apiClient.putJson('/api/subscriptions/users/$email', {
      'tier': tier,
    });
  }
}
