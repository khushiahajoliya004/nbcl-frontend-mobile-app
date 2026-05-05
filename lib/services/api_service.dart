import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

// Callback for unauthorized access
typedef UnauthorizedCallback = void Function();

class ApiService {
  static final ApiService _instance = ApiService._internal();
  late String baseUrl;
  late int timeout;
  String? _token;
  
  // Callback to notify when token is invalid/expired
  static UnauthorizedCallback? onUnauthorized;

  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    baseUrl = dotenv.env['API_BASE_URL'] ?? 'https://soapi.accomation.io/api';
    timeout = int.parse(dotenv.env['API_TIMEOUT'] ?? '30');
  }

  // Getter for token
  String? get token => _token;
  
  // Check if token exists
  bool get hasToken => _token != null && _token!.isNotEmpty;

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    _token = token;
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
    _token = null;
  }
  
  Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(userData));
  }
  
  Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataStr = prefs.getString('user_data');
    if (userDataStr != null) {
      return jsonDecode(userDataStr);
    }
    return null;
  }

  Map<String, String> _getHeaders() {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<dynamic> post(String endpoint, {required Map<String, dynamic> body}) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http
          .post(
            url,
            headers: _getHeaders(),
            body: jsonEncode(body),
          )
          .timeout(Duration(seconds: timeout));

      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException('Request timeout. Please try again.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  Future<dynamic> get(String endpoint) async {
    // Check if token exists before making authenticated requests
    if (!endpoint.contains('/auth/') && !hasToken) {
      await clearToken();
      onUnauthorized?.call();
      throw UnauthorizedException('No authentication token found');
    }
    
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http
          .get(
            url,
            headers: _getHeaders(),
          )
          .timeout(Duration(seconds: timeout));

      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException('Request timeout. Please try again.');
    } catch (e) {
      if (e is ApiException) rethrow;
      if (e is UnauthorizedException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  Future<dynamic> patch(String endpoint, {required Map<String, dynamic> body}) async {
    // Check if token exists before making authenticated requests
    if (!hasToken) {
      await clearToken();
      onUnauthorized?.call();
      throw UnauthorizedException('No authentication token found');
    }
    
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http
          .patch(
            url,
            headers: _getHeaders(),
            body: jsonEncode(body),
          )
          .timeout(Duration(seconds: timeout));

      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException('Request timeout. Please try again.');
    } catch (e) {
      if (e is ApiException) rethrow;
      if (e is UnauthorizedException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 401) {
      clearToken();
      onUnauthorized?.call();
      throw UnauthorizedException('Session expired. Please login again.');
    } else if (response.statusCode == 403) {
      throw ApiException('Access denied');
    } else if (response.statusCode == 404) {
      throw ApiException('Not found');
    } else if (response.statusCode >= 500) {
      throw ApiException('Server error. Please try again later.');
    } else {
      try {
        final errorBody = jsonDecode(response.body);
        throw ApiException(errorBody['message'] ?? 'Error occurred');
      } catch (e) {
        if (e is ApiException) rethrow;
        throw ApiException('Error occurred');
      }
    }
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class UnauthorizedException implements Exception {
  final String message;
  UnauthorizedException(this.message);

  @override
  String toString() => message;
}
