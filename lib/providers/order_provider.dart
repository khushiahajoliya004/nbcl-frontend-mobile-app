import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';

class OrderProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<RateSheetProduct> _products = [];
  List<OrderItem> _orderItems = [];
  List<SalesOrder> _orders = [];
  List<SalesOrder> _pendingApprovals = [];
  bool _isLoading = false;
  bool _isLoadingOrders = false;
  bool _isLoadingApprovals = false;
  bool _isSubmitting = false;
  bool _isProcessingApproval = false;
  String? _error;

  List<RateSheetProduct> get products => _products;
  List<OrderItem> get orderItems => _orderItems;
  List<SalesOrder> get orders => _orders;
  List<SalesOrder> get pendingApprovals => _pendingApprovals;
  bool get isLoading => _isLoading;
  bool get isLoadingOrders => _isLoadingOrders;
  bool get isLoadingApprovals => _isLoadingApprovals;
  bool get isSubmitting => _isSubmitting;
  bool get isProcessingApproval => _isProcessingApproval;
  String? get error => _error;

  double get totalAmount {
    return _orderItems.fold(0, (sum, item) => sum + item.amount);
  }

  int get totalItems {
    return _orderItems.where((item) => item.quantity > 0).length;
  }

  Future<void> fetchOrders(
      {int page = 1,
      int limit = 50,
      DateTime? dateFrom,
      DateTime? dateTo}) async {
    _isLoadingOrders = true;
    _error = null;
    notifyListeners();

    try {
      String url = '/sales-orders?page=$page&limit=$limit';
      if (dateFrom != null) {
        url += '&dateFrom=${dateFrom.toIso8601String().split('T')[0]}';
      }
      if (dateTo != null) {
        url += '&dateTo=${dateTo.toIso8601String().split('T')[0]}';
      }
      final response = await _apiService.get(url);

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final ordersList = data['data'] as List<dynamic>? ?? [];

        _orders = ordersList.map((item) => SalesOrder.fromJson(item)).toList();
      } else {
        _error = response['message'] ?? 'Failed to load orders';
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoadingOrders = false;
    notifyListeners();
  }

  Future<SalesOrder?> fetchOrderById(String orderId) async {
    try {
      final response = await _apiService.get('/sales-orders/$orderId');

      if (response['success'] == true && response['data'] != null) {
        return SalesOrder.fromJson(response['data']);
      }
      return null;
    } catch (e) {
      _error = e.toString();
      return null;
    }
  }

  Future<void> fetchProductsWithPrices(String categoryId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Fetch active rate sheet with all products and prices
      final response = await _apiService.get('/rate-matrix/active');

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final items = data['items'] as List<dynamic>? ?? [];

        _products =
            items.map((item) => RateSheetProduct.fromJson(item)).toList();

        // Initialize order items with prices for the selected category
        _orderItems = _products.map((p) {
          final price = p.getPriceForCategory(categoryId);
          final gstPercent = p.getGstPercentForCategory(categoryId);
          final priceWithGst = p.getPriceWithGstForCategory(categoryId);
          return OrderItem(
            productId: p.product.id,
            productName: p.product.name,
            productCode: p.product.code,
            unit: p.product.packingDisplay,
            baseUnit: p.product.unit,
            packingSize: p.product.packingSize,
            basePrice: p.basePrice,
            rate: price,
            gstPercent: gstPercent,
            priceWithGst: priceWithGst,
            images: p.product.images,
            quantity: 0,
            packingSizes: p.product.packingSizes,
          );
        }).toList();

        _isLoading = false;
        notifyListeners();
      } else {
        _error = response['message'] ?? 'Failed to load products';
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateQuantity(String productId, double quantity) {
    final index = _orderItems.indexWhere((item) => item.productId == productId);
    if (index != -1) {
      _orderItems[index].quantity = quantity < 0 ? 0 : quantity;
      notifyListeners();
    }
  }

  void setQuantity(String productId, double quantity) {
    final index = _orderItems.indexWhere((item) => item.productId == productId);
    if (index != -1) {
      _orderItems[index].quantity = quantity < 0 ? 0 : quantity;
      notifyListeners();
    }
  }

  void incrementQuantity(String productId) {
    final index = _orderItems.indexWhere((item) => item.productId == productId);
    if (index != -1) {
      final item = _orderItems[index];
      // For decimal units (MT, Kg, Liter), increment by 0.5, otherwise by 1
      final increment = item.supportsDecimal ? 0.5 : 1.0;
      _orderItems[index].quantity += increment;
      notifyListeners();
    }
  }

  void decrementQuantity(String productId) {
    final index = _orderItems.indexWhere((item) => item.productId == productId);
    if (index != -1 && _orderItems[index].quantity > 0) {
      final item = _orderItems[index];
      // For decimal units (MT, Kg, Liter), decrement by 0.5, otherwise by 1
      final decrement = item.supportsDecimal ? 0.5 : 1.0;
      _orderItems[index].quantity =
          (_orderItems[index].quantity - decrement).clamp(0, double.infinity);
      notifyListeners();
    }
  }

  Future<bool> submitOrder(
    String distributorId,
    String categoryId, {
    String? consigneeId,
    String? visitId,
    String? freightType,
    String? remarks,
    String? shipToName,
    String? shipToAddress,
  }) async {
    if (totalItems == 0) {
      _error = 'Please add at least one product';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final orderData = {
        'distributorId': distributorId,
        'categoryId': categoryId,
        if (consigneeId != null) 'consigneeId': consigneeId,
        'items': _orderItems
            .where((item) => item.quantity > 0)
            .map((item) => item.toJson())
            .toList(),
        if (freightType != null) 'freightType': freightType,
        if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
        if (shipToName != null && shipToName.isNotEmpty)
          'shipToName': shipToName,
        if (shipToAddress != null && shipToAddress.isNotEmpty)
          'shipToAddress': shipToAddress,
      };

      final response = await _apiService.post('/sales-orders', body: orderData);

      if (response['success'] == true) {
        // If visitId is provided, link the order to the visit
        if (visitId != null && response['data'] != null) {
          final orderId = response['data']['id'];
          if (orderId != null) {
            await _linkOrderToVisit(visitId, orderId);
          }
        }

        _isSubmitting = false;
        // Clear order items after successful submission
        clearOrder();
        notifyListeners();
        return true;
      } else {
        _error = response['message'] ?? 'Failed to submit order';
        _isSubmitting = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _linkOrderToVisit(String visitId, String orderId) async {
    try {
      await _apiService.patch('/sales-planning/visits/$visitId/link-order',
          body: {'orderId': orderId});
    } catch (e) {
      // Log error but don't fail the order submission
      debugPrint('Failed to link order to visit: $e');
    }
  }

  void clearOrder() {
    for (var item in _orderItems) {
      item.quantity = 0;
    }
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Approval Methods
  Future<List<Map<String, dynamic>>> fetchPlants() async {
    try {
      final response = await _apiService.get('/plants?page=1&limit=100');
      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final plantsList =
            data['data'] as List<dynamic>? ?? data as List<dynamic>? ?? [];
        return plantsList.map((p) => Map<String, dynamic>.from(p)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<void> fetchPendingApprovals({int page = 1, int limit = 50}) async {
    _isLoadingApprovals = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService
          .get('/sales-orders/pending/approval?page=$page&limit=$limit');

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final ordersList = data['data'] as List<dynamic>? ?? [];

        _pendingApprovals =
            ordersList.map((item) => SalesOrder.fromJson(item)).toList();
        _isLoadingApprovals = false;
        notifyListeners();
      } else {
        _error = response['message'] ?? 'Failed to load pending approvals';
        _isLoadingApprovals = false;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      _isLoadingApprovals = false;
      notifyListeners();
    }
  }

  Future<bool> approveOrder(String orderId,
      {String? remarks,
      double? creditLimit,
      double? ureaConsumption,
      List<Map<String, dynamic>>? itemPlantAssignments}) async {
    _isProcessingApproval = true;
    _error = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{'remarks': remarks ?? ''};
      if (creditLimit != null) body['creditLimit'] = creditLimit;
      if (ureaConsumption != null) body['ureaConsumption'] = ureaConsumption;
      if (itemPlantAssignments != null)
        body['itemPlantAssignments'] = itemPlantAssignments;

      final response = await _apiService.post(
        '/sales-orders/$orderId/approve',
        body: body,
      );

      _isProcessingApproval = false;

      if (response['success'] == true) {
        // Refresh the list so order stays visible with updated status
        await fetchPendingApprovals();
        _isProcessingApproval = false;
        notifyListeners();
        return true;
      } else {
        _error = response['message'] ?? 'Failed to approve order';
        _isProcessingApproval = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isProcessingApproval = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectOrder(String orderId, String reason) async {
    _isProcessingApproval = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        '/sales-orders/$orderId/reject',
        body: {'reason': reason},
      );

      _isProcessingApproval = false;

      if (response['success'] == true) {
        // Refresh the list so order stays visible with updated status
        await fetchPendingApprovals();
        _isProcessingApproval = false;
        notifyListeners();
        return true;
      } else {
        _error = response['message'] ?? 'Failed to reject order';
        _isProcessingApproval = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isProcessingApproval = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getApprovalHistory(String orderId) async {
    try {
      final response =
          await _apiService.get('/sales-orders/$orderId/approval-history');

      if (response['success'] == true && response['data'] != null) {
        return List<Map<String, dynamic>>.from(response['data']);
      }
      return [];
    } catch (e) {
      _error = e.toString();
      return [];
    }
  }

  Future<Map<String, dynamic>?> getApprovalFlowInfo() async {
    try {
      final response =
          await _apiService.get('/sales-orders/info/approval-flow');

      if (response['success'] == true && response['data'] != null) {
        return response['data'];
      }
      return null;
    } catch (e) {
      _error = e.toString();
      return null;
    }
  }

  Future<Map<String, int>> getOrderCountsByStatus() async {
    try {
      final response = await _apiService.get('/sales-orders/stats/by-status');

      if (response['success'] == true && response['data'] != null) {
        return Map<String, int>.from(response['data']);
      }
      return {};
    } catch (e) {
      _error = e.toString();
      return {};
    }
  }

  /// Cancel an order — only allowed when status is PENDING
  Future<bool> cancelOrder(String orderId) async {
    try {
      final response = await _apiService.patch(
        '/sales-orders/$orderId/status',
        body: {'status': 'CANCELLED'},
      );
      if (response['success'] == true) {
        _orders.removeWhere((o) => o.id == orderId);
        notifyListeners();
        return true;
      }
      _error = response['message'] ?? 'Failed to cancel order';
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Update an existing order — only allowed when status is PENDING
  Future<bool> updateOrder(
    String orderId,
    String distributorId,
    String categoryId,
    List<Map<String, dynamic>> items, {
    String? consigneeId,
  }) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final body = {
        'distributorId': distributorId,
        'categoryId': categoryId,
        'items': items,
        if (consigneeId != null) 'consigneeId': consigneeId,
      };

      final response =
          await _apiService.patch('/sales-orders/$orderId', body: body);

      _isSubmitting = false;
      if (response['success'] == true) {
        await fetchOrders();
        return true;
      }
      _error = response['message'] ?? 'Failed to update order';
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Update an existing MULTIPLE delivery order — only allowed when status is PENDING
  Future<bool> updateMultipleOrder(
    String orderId,
    String distributorId,
    String categoryId,
    List<Map<String, dynamic>> deliveries,
  ) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final body = {
        'distributorId': distributorId,
        'categoryId': categoryId,
        'deliveries': deliveries,
      };

      final response = await _apiService
          .patch('/sales-orders/$orderId/multiple', body: body);

      _isSubmitting = false;
      if (response['success'] == true) {
        await fetchOrders();
        return true;
      }
      _error = response['message'] ?? 'Failed to update order';
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }
}
