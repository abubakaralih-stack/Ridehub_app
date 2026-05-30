import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../../../core/services/api_service.dart';

/// Authentication state
class AuthState {
  final bool isLoading;
  final String? error;
  final String? userId;
  final String? role;
  final String? token;
  final bool isAuthenticated;

  const AuthState({
    this.isLoading = false,
    this.error,
    this.userId,
    this.role,
    this.token,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    bool? isLoading,
    String? error,
    String? userId,
    String? role,
    String? token,
    bool? isAuthenticated,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      token: token ?? this.token,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

/// Notifier for authentication state
class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _apiService;
  final Ref _ref; // For reading other providers if needed

  AuthNotifier(this._apiService, this._ref) : super(const AuthState()) {
    // Load authentication state from SharedPreferences when the notifier is created
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    final userId = prefs.getString('user_id');
    final role = prefs.getString('role');

    if (token != null && userId != null && role != null) {
      state = state.copyWith(
        userId: userId,
        role: role,
        token: token,
        isAuthenticated: true,
      );
    }
  }

  Future<void> _saveAuthState({
    required String token,
    required String userId,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', token);
    await prefs.setString('user_id', userId);
    await prefs.setString('role', role);
  }

  Future<void> clearAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('user_id');
    await prefs.remove('role');
  }

  /// Register a new user
  Future<void> registerUser({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiService.post(
        '/auth/register',
        data: {
          'full_name': name,
          'email': email,
          'password': password,
          'phone_number': phone,
          'role': role,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final String message = data['message'] as String;
      // Registration successful, we can show a message via state if needed, but for now we just reset loading.
      state = state.copyWith(isLoading: false);
      // Optionally, we could show a success message in the state, but the UI can handle it via a callback or by checking for absence of error.
    } catch (e) {
      String errorMessage = 'Registration failed';
      if (e is DioException) {
        if (e.response != null) {
          // Try to get the error message from the response
          errorMessage = e.response?.data['message'] ?? e.message ?? errorMessage;
        } else {
          errorMessage = e.message ?? errorMessage;
        }
      } else {
        errorMessage = e.toString();
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
      rethrow;
    }
  }

  /// Login user with email and password
  Future<void> loginUser(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiService.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final token = data['access_token'] as String;
      final userId = data['user_id'] as String;
      final role = data['role'] as String;

      await _saveAuthState(
        token: token,
        userId: userId,
        role: role,
      );

      state = state.copyWith(
        isLoading: false,
        userId: userId,
        role: role,
        token: token,
        isAuthenticated: true,
      );
    } catch (e) {
      String errorMessage = 'Login failed';
      if (e is DioException) {
        if (e.response != null) {
          errorMessage = e.response?.data['message'] ?? e.message ?? errorMessage;
        } else {
          errorMessage = e.message ?? errorMessage;
        }
      } else {
        errorMessage = e.toString();
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
      rethrow;
    }
  }

  /// Logout the user
  Future<void> logout() async {
    await clearAuthState();
    state = const AuthState();
  }
}

/// Provider for AuthNotifier
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final apiService = ApiService();
  return AuthNotifier(apiService, ref);
});
