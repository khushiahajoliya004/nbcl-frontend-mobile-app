import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/order_model.dart';

class DashboardStats {
  final int todayOrders;
  final int pendingOrders;
  final int completedOrders;
  final int totalOrders;
  final double todayAmount;

  DashboardStats({
    required this.todayOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.totalOrders,
    required this.todayAmount,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      todayOrders: json['todayOrders'] ?? 0,
      pendingOrders: json['pendingOrders'] ?? 0,
      completedOrders: json['completedOrders'] ?? 0,
      totalOrders: json['totalOrders'] ?? 0,
      todayAmount: double.tryParse(json['todayAmount']?.toString() ?? '0') ?? 0,
    );
  }

  factory DashboardStats.empty() {
    return DashboardStats(
      todayOrders: 0,
      pendingOrders: 0,
      completedOrders: 0,
      totalOrders: 0,
      todayAmount: 0,
    );
  }
}

class DashboardProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  DashboardStats _stats = DashboardStats.empty();
  List<SalesOrder> _recentOrders = [];
  bool _isLoading = false;
  String? _error;

  DashboardStats get stats => _stats;
  List<SalesOrder> get recentOrders => _recentOrders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchDashboardStats() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Fetch stats
      final statsResponse = await _apiService.get('/sales-orders/dashboard');

      if (statsResponse['success'] == true && statsResponse['data'] != null) {
        _stats = DashboardStats.fromJson(statsResponse['data']);
      }

      // Fetch recent orders (last 5)
      final ordersResponse = await _apiService.get('/sales-orders?limit=5&page=1');

      if (ordersResponse['success'] == true && ordersResponse['data'] != null) {
        final data = ordersResponse['data'];
        // The response has nested structure: data.data contains the orders array
        List<dynamic> ordersList;
        if (data is Map && data.containsKey('data')) {
          ordersList = data['data'] as List<dynamic>;
        } else if (data is List) {
          ordersList = data;
        } else {
          ordersList = [];
        }
        
        _recentOrders = ordersList
            .map((json) => SalesOrder.fromJson(json))
            .toList();
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Dashboard error: $e');
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
