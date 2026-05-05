import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../models/sales_visit_model.dart';

class SalesPlanningProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<SalesVisit> _visits = [];
  List<Salesman> _salesmen = [];
  SalesPlanningStats? _stats;
  SalesVisit? _activeVisit;
  SalesVisitDetails? _visitDetails;
  bool _isLoading = false;
  String? _error;
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalItems = 0;

  List<SalesVisit> get visits => _visits;
  List<Salesman> get salesmen => _salesmen;
  SalesPlanningStats? get stats => _stats;
  SalesVisit? get activeVisit => _activeVisit;
  SalesVisitDetails? get visitDetails => _visitDetails;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  int get totalItems => _totalItems;

  Future<void> loadStats() async {
    try {
      final response = await _apiService.get('/sales-planning/dashboard');
      if (response['success'] == true) {
        _stats = SalesPlanningStats.fromJson(response['data']);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading stats: $e');
    }
  }

  Future<void> loadVisits({
    int page = 1,
    String? status,
    String? search,
    String? startDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String endpoint = '/sales-planning/visits?page=$page&limit=10';
      if (status != null && status != 'ALL') endpoint += '&status=$status';
      if (search != null && search.isNotEmpty) endpoint += '&search=$search';
      if (startDate != null) endpoint += '&startDate=$startDate';

      final response = await _apiService.get(endpoint);
      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        _visits = (data['data'] as List)
            .map((v) => SalesVisit.fromJson(v))
            .toList();
        _currentPage = data['page'] ?? 1;
        _totalPages = data['pages'] ?? 1;
        _totalItems = data['total'] ?? 0;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSalesmen() async {
    try {
      final response = await _apiService.get('/sales-planning/salesmen');
      if (response['success'] == true) {
        _salesmen = (response['data'] as List)
            .map((s) => Salesman.fromJson(s))
            .toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading salesmen: $e');
    }
  }

  Future<bool> createVisit({
    required String salesmanId,
    required String distributorId,
    String? location,
    required String visitDate,
    String? visitTime,
    required String activityType,
    String? comments,
  }) async {
    try {
      final response = await _apiService.post('/sales-planning/visits', body: {
        'salesmanId': salesmanId,
        'distributorId': distributorId,
        'location': location,
        'visitDate': visitDate,
        'visitTime': visitTime,
        'activityType': activityType,
        'comments': comments,
      });
      if (response['success'] == true) {
        await loadVisits();
        await loadStats();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateVisitStatus(String visitId, String status) async {
    try {
      final response = await _apiService.patch(
        '/sales-planning/visits/$visitId/status',
        body: {'status': status},
      );
      if (response['success'] == true) {
        final index = _visits.indexWhere((v) => v.id == visitId);
        if (index != -1) {
          await loadVisits(page: _currentPage);
          await loadStats();
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Start a visit (check-in)
  Future<bool> startVisit(String visitId, {double? latitude, double? longitude}) async {
    try {
      final response = await _apiService.patch(
        '/sales-planning/visits/$visitId/start',
        body: {
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
        },
      );
      if (response['success'] == true) {
        await loadVisits(page: _currentPage);
        await loadStats();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Complete visit without order
  Future<bool> completeVisitNoOrder(String visitId, {String? remarks}) async {
    try {
      final response = await _apiService.patch(
        '/sales-planning/visits/$visitId/complete-no-order',
        body: {'remarks': remarks},
      );
      if (response['success'] == true) {
        await loadVisits(page: _currentPage);
        await loadStats();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Get active visit for a distributor
  Future<SalesVisit?> getActiveVisitForDistributor(String distributorId) async {
    try {
      final response = await _apiService.get('/sales-planning/active-visit/$distributorId');
      if (response['success'] == true && response['data'] != null) {
        _activeVisit = SalesVisit.fromJson(response['data']);
        notifyListeners();
        return _activeVisit;
      }
      _activeVisit = null;
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Error getting active visit: $e');
      return null;
    }
  }

  // Get visit details with order info
  Future<SalesVisitDetails?> getVisitDetails(String visitId) async {
    try {
      final response = await _apiService.get('/sales-planning/visits/$visitId/details');
      if (response['success'] == true && response['data'] != null) {
        _visitDetails = SalesVisitDetails.fromJson(response['data']);
        notifyListeners();
        return _visitDetails;
      }
      return null;
    } catch (e) {
      debugPrint('Error getting visit details: $e');
      return null;
    }
  }

  // Link order to visit
  Future<bool> linkOrderToVisit(String visitId, String orderId) async {
    try {
      final response = await _apiService.patch(
        '/sales-planning/visits/$visitId/link-order',
        body: {'orderId': orderId},
      );
      if (response['success'] == true) {
        await loadVisits(page: _currentPage);
        await loadStats();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearActiveVisit() {
    _activeVisit = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
