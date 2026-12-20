import 'package:flutter/foundation.dart';

import '../models/auth_models.dart';
import 'api_client.dart';
import 'secure_session_store.dart';

class AuthService extends ChangeNotifier {
  AuthService(
    this.apiClient, {
    SecureSessionStore? sessionStore,
  }) : _sessionStore = sessionStore ?? SecureSessionStore();

  final ApiClient apiClient;
  final SecureSessionStore _sessionStore;

  AuthUser? _currentUser;
  String? _token;

  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  Future<void> restoreSession() async {
    final savedToken = await _sessionStore.readToken();

    if (savedToken == null || savedToken.isEmpty) {
      return;
    }

    _token = savedToken;
    apiClient.setToken(savedToken);

    try {
      final json = await apiClient.getJson('/api/auth/me');
      _currentUser = AuthUser.fromJson(Map<String, dynamic>.from(json));
    } catch (_) {
      await logout();
    }

    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final json = await apiClient.postJson('/api/auth/login', {
      'email': email,
      'password': password,
    });

    await _applyAuthResponse(
      AuthResponse.fromJson(Map<String, dynamic>.from(json)),
    );
  }

  Future<void> register(String email, String password) async {
    final json = await apiClient.postJson('/api/auth/register', {
      'email': email,
      'password': password,
    });

    await _applyAuthResponse(
      AuthResponse.fromJson(Map<String, dynamic>.from(json)),
    );
  }

  Future<void> _applyAuthResponse(AuthResponse response) async {
    _token = response.token;
    _currentUser = response.user;
    apiClient.setToken(_token);

    await _sessionStore.writeToken(_token!);

    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    apiClient.setToken(null);

    await _sessionStore.clearToken();

    notifyListeners();
  }
}
