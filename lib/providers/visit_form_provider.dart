import 'package:flutter/material.dart';
import '../models/visit_form_model.dart';
import '../services/api_service.dart';

class VisitFormProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  VisitFormTemplate? _defaultTemplate;
  bool _isLoading = false;
  String? _error;
  bool _isSubmitting = false;

  VisitFormTemplate? get defaultTemplate => _defaultTemplate;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isSubmitting => _isSubmitting;

  Future<void> loadDefaultTemplate() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.get('/visit-forms/templates/default');
      
      if (response['success'] == true && response['data'] != null) {
        _defaultTemplate = VisitFormTemplate.fromJson(response['data']);
      } else {
        _defaultTemplate = null;
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<VisitFormTemplate?> getTemplate(String templateId) async {
    try {
      final response = await _apiService.get('/visit-forms/templates/$templateId');
      
      if (response['success'] == true && response['data'] != null) {
        return VisitFormTemplate.fromJson(response['data']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> submitResponse({
    required String visitId,
    required String templateId,
    required String distributorId,
    required List<FormAnswer> answers,
    double? latitude,
    double? longitude,
  }) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        '/visit-forms/responses',
        body: {
          'visitId': visitId,
          'templateId': templateId,
          'distributorId': distributorId,
          'answers': answers.map((a) => a.toJson()).toList(),
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
        },
      );

      _isSubmitting = false;
      notifyListeners();
      
      return response['success'] == true;
    } catch (e) {
      _error = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>?> getVisitResponses(String visitId) async {
    try {
      final response = await _apiService.get('/visit-forms/responses/visit/$visitId');
      
      if (response['success'] == true) {
        return response['data'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
