import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  User? _user;
  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;
  String? _accessToken;
  bool _isInitialized = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;
  String? get accessToken => _accessToken;
  bool get isInitialized => _isInitialized;

  AuthProvider() {
    _initializeAuth();
    // Set up unauthorized callback
    ApiService.onUnauthorized = _handleUnauthorized;
  }

  void _handleUnauthorized() {
    // Auto logout when token is invalid
    logout();
  }

  Future<void> _initializeAuth() async {
    try {
      await _apiService.loadToken();
      
      if (_apiService.hasToken) {
        // Load saved user data
        final userData = await _apiService.getUserData();
        if (userData != null) {
          _user = User.fromJson(userData);
          _accessToken = _apiService.token;
          _isAuthenticated = true;
        } else {
          // Token exists but no user data, clear everything
          await _apiService.clearToken();
          _isAuthenticated = false;
        }
      } else {
        _isAuthenticated = false;
      }
    } catch (e) {
      _isAuthenticated = false;
    }
    
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        '/auth/login',
        body: {
          'email': email,
          'password': password,
        },
      );

      if (response['success'] == true && response['data'] != null) {
        final userData = response['data'];
        final accessToken = userData['accessToken'];

        // Save token
        await _apiService.saveToken(accessToken);
        _accessToken = accessToken;

        // Parse and save user data
        _user = User.fromJson(userData);
        await _apiService.saveUserData(userData);
        
        _isAuthenticated = true;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = response['message'] ?? 'Login failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.clearToken();
    _user = null;
    _accessToken = null;
    _isAuthenticated = false;
    _error = null;
    notifyListeners();
  }

  // Check if session is valid
  Future<bool> checkSession() async {
    if (!_apiService.hasToken) {
      await logout();
      return false;
    }
    return true;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> refreshUser() async {
    try {
      final response = await _apiService.get('/auth/me');
      if (response['success'] == true && response['data'] != null) {
        _user = User.fromJson(response['data']);
        await _apiService.saveUserData(response['data']);
        notifyListeners();
      }
    } catch (e) {
      // Silently fail - user data will be refreshed on next login
    }
  }
}
