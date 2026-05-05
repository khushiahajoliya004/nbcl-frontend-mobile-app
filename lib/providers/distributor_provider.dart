import 'package:flutter/material.dart';
import '../models/distributor_model.dart';
import '../services/api_service.dart';

class DistributorProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Distributor> _distributors = [];
  bool _isLoading = false;
  String? _error;
  bool _isUpdatingLocation = false;

  List<Distributor> get distributors => _distributors;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isUpdatingLocation => _isUpdatingLocation;

  Future<void> fetchDistributors(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Fetch distributors assigned to the user
      final response = await _apiService.get('/user-distributor-mapping/user/$userId?page=1&limit=10000');

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final mappingsList = (data is List)
            ? data
            : (data['data'] is List)
                ? data['data']
                : [];

        // Extract distributor from each mapping
        _distributors = (mappingsList as List)
            .where((item) => item['distributor'] != null && item['status'] == 'ACTIVE')
            .map((item) => Distributor.fromJson(item['distributor']))
            .toList();
        
        _isLoading = false;
        notifyListeners();
      } else {
        _error = response['message'] ?? 'Failed to load distributors';
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateDistributorLocation(String distributorId, double latitude, double longitude) async {
    _isUpdatingLocation = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.patch(
        '/distributors/$distributorId/location',
        body: {
          'latitude': latitude,
          'longitude': longitude,
        },
      );

      if (response['success'] == true) {
        // Update local distributor data
        final index = _distributors.indexWhere((d) => d.id == distributorId);
        if (index != -1) {
          _distributors[index] = _distributors[index].copyWith(
            latitude: latitude,
            longitude: longitude,
          );
        }
        _isUpdatingLocation = false;
        notifyListeners();
        return true;
      } else {
        _error = response['message'] ?? 'Failed to update location';
        _isUpdatingLocation = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isUpdatingLocation = false;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
